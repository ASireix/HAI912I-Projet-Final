import 'dart:convert';
import 'dart:io';

import 'package:app/app.dart';
import 'package:app/config/card_address_store.dart';
import 'package:app/sensors/sensor_reading.dart';
import 'package:app/sensors/sensor_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

class FakeSensorRepository implements SensorRepository {
  FakeSensorRepository(this.address);

  final Uri address;

  @override
  Future<List<SensorReading>> fetchSensors() async => [
    SensorReading(
      id: 1,
      name: 'temp_${address.port}',
      type: 'temperature',
      unit: 'C',
      value: 21.5,
      uptimeMs: 12000,
    ),
  ];
}

void main() {
  late List<Uri> depotsCrees;

  Future<MemoryCardAddressStore> lancer(
    WidgetTester tester, {
    Uri? enregistree,
    Uri? parDefaut,
  }) async {
    depotsCrees = [];
    final store = MemoryCardAddressStore(enregistree);
    await tester.pumpWidget(
      TtgoApp(
        addressStore: store,
        defaultAddress: parDefaut,
        repositoryFor: (address) {
          depotsCrees.add(address);
          return FakeSensorRepository(address);
        },
      ),
    );
    await tester.pumpAndSettle();
    return store;
  }

  testWidgets(
    'premier lancement : demande l’adresse puis affiche les mesures',
    (tester) async {
      final store = await lancer(tester);
      expect(find.text('Adresse de la carte'), findsWidgets);
      expect(depotsCrees, isEmpty);

      await tester.enterText(find.byType(TextField), 'localhost:8080');
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();

      expect(store.address, Uri.parse('http://localhost:8080'));
      expect(depotsCrees, [Uri.parse('http://localhost:8080')]);
      expect(find.text('Capteurs'), findsOneWidget);
      expect(find.text('temp_8080'), findsOneWidget);
    },
  );

  testWidgets('une adresse enregistrée est utilisée directement', (
    tester,
  ) async {
    await lancer(tester, enregistree: Uri.parse('http://192.168.1.20'));

    expect(depotsCrees, [Uri.parse('http://192.168.1.20')]);
    expect(find.text('Capteurs'), findsOneWidget);
  });

  testWidgets('l’adresse enregistrée passe avant l’adresse par défaut', (
    tester,
  ) async {
    await lancer(
      tester,
      enregistree: Uri.parse('http://192.168.1.20'),
      parDefaut: Uri.parse('http://localhost:8080'),
    );

    expect(depotsCrees, [Uri.parse('http://192.168.1.20')]);
  });

  testWidgets('sans adresse enregistrée, l’adresse par défaut est utilisée', (
    tester,
  ) async {
    await lancer(tester, parDefaut: Uri.parse('http://localhost:8080'));

    expect(depotsCrees, [Uri.parse('http://localhost:8080')]);
    expect(find.text('temp_8080'), findsOneWidget);
  });

  testWidgets('changer d’adresse recharge les mesures de la nouvelle carte', (
    tester,
  ) async {
    final store = await lancer(
      tester,
      enregistree: Uri.parse('http://localhost:8080'),
    );
    expect(find.text('temp_8080'), findsOneWidget);

    await tester.tap(
      find.byTooltip('Adresse de la carte (http://localhost:8080)'),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'localhost:9000');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(store.address, Uri.parse('http://localhost:9000'));
    expect(depotsCrees.last, Uri.parse('http://localhost:9000'));
    expect(find.text('temp_9000'), findsOneWidget);
    expect(find.text('temp_8080'), findsNothing);
  });

  testWidgets('une saisie invalide laisse l’appli sur l’ancienne carte', (
    tester,
  ) async {
    final store = await lancer(
      tester,
      enregistree: Uri.parse('http://localhost:8080'),
    );

    await tester.tap(
      find.byTooltip('Adresse de la carte (http://localhost:8080)'),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ftp://carte');
    await tester.tap(find.text('Enregistrer'));
    await tester.pump();
    expect(find.textContaining('http:// ou https://'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(store.address, Uri.parse('http://localhost:8080'));
    expect(find.text('temp_8080'), findsOneWidget);
  });

  testWidgets('parcours complet avec le dépôt HTTP et l’exemple synthétique', (
    tester,
  ) async {
    final exemple = File('../api/exemples/sensors_synthetique.json')
        .readAsBytesSync();
    final requetes = <Uri>[];
    final client = MockClient((request) async {
      requetes.add(request.url);
      return http.Response.bytes(exemple, 200);
    });
    addTearDown(client.close);

    await tester.pumpWidget(
      TtgoApp(
        addressStore: MemoryCardAddressStore(
          Uri.parse('http://ttgo.test:8080'),
        ),
        repositoryFor: TtgoApp.httpRepositories(client),
      ),
    );
    await tester.pumpAndSettle();

    expect(requetes.first, Uri.parse('http://ttgo.test:8080/api/sensors'));
    final noms = [
      for (final s in (jsonDecode(utf8.decode(exemple)) as Map)['sensors'])
        s['name'] as String,
    ];
    for (final nom in noms) {
      expect(find.text(nom), findsOneWidget);
    }
    expect(find.text('Mesure indisponible'), findsOneWidget);
  });

  testWidgets('l’horloge injectée date les mesures affichées', (tester) async {
    await tester.pumpWidget(
      TtgoApp(
        addressStore: MemoryCardAddressStore(Uri.parse('http://ttgo.test')),
        repositoryFor: FakeSensorRepository.new,
        clock: () => DateTime(2027, 1, 2, 12, 34, 56),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mis à jour à 12:34:56'), findsOneWidget);
  });
}
