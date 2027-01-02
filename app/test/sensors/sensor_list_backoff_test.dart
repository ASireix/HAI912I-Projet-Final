import 'package:app/sensors/sensor_list_page.dart';
import 'package:app/sensors/sensor_reading.dart';
import 'package:app/sensors/sensor_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Dépôt dont chaque lecture réussit ou échoue selon [enLigne], et qui
/// note l'instant (horloge simulée du test) de chaque appel.
class CarteSimulee implements SensorRepository {
  CarteSimulee(this.horloge);

  final Duration Function() horloge;
  bool enLigne = false;
  final appels = <Duration>[];

  @override
  Future<List<SensorReading>> fetchSensors() async {
    appels.add(horloge());
    if (!enLigne) throw Exception('carte injoignable');
    return const [
      SensorReading(
        id: 1,
        name: 'temp_1',
        type: 'temperature',
        unit: 'C',
        value: 22,
        uptimeMs: 12000,
      ),
    ];
  }
}

void main() {
  late Duration temps;
  late CarteSimulee carte;

  Future<void> ouvrir(WidgetTester tester) async {
    temps = Duration.zero;
    carte = CarteSimulee(() => temps);
    await tester.pumpWidget(
      MaterialApp(home: SensorListPage(repository: carte)),
    );
    await tester.pump();
  }

  /// Avance l'horloge simulée et laisse les minuteries se déclencher.
  Future<void> avancer(WidgetTester tester, Duration d) async {
    temps += d;
    await tester.pump(d);
  }

  testWidgets('échecs répétés : 5, 10, 20, 30, 30 s, puis reprise à 5 s', (
    tester,
  ) async {
    await ouvrir(tester);
    expect(carte.appels, [Duration.zero]);
    expect(
      find.text('Nouvelle tentative automatique dans 5 s'),
      findsOneWidget,
    );

    // Avance seconde par seconde : chaque appel est daté à la seconde près.
    Future<void> jusqua(int secondes) async {
      while (temps.inSeconds < secondes) {
        await avancer(tester, const Duration(seconds: 1));
      }
    }

    await jusqua(95);
    expect(carte.appels.map((d) => d.inSeconds), [0, 5, 15, 35, 65, 95]);
    expect(
      find.text('Nouvelle tentative automatique dans 30 s'),
      findsOneWidget,
    );

    // La carte revient : la tentative suivante (à 125 s) réussit.
    carte.enLigne = true;
    await jusqua(125);
    expect(carte.appels.last.inSeconds, 125);
    expect(find.text('22.0 C'), findsOneWidget);
    expect(find.textContaining('Nouvelle tentative'), findsNothing);

    // Rythme normal retrouvé.
    await jusqua(130);
    expect(carte.appels.map((d) => d.inSeconds).skip(6), [125, 130]);
  });

  testWidgets('aucune lecture avant la fin du délai', (tester) async {
    await ouvrir(tester);
    await avancer(tester, const Duration(seconds: 5)); // 2e échec à 5 s
    expect(carte.appels.length, 2);

    await avancer(tester, const Duration(milliseconds: 9999));
    expect(carte.appels.length, 2, reason: 'le délai est maintenant de 10 s');
    await avancer(tester, const Duration(milliseconds: 1));
    expect(carte.appels.length, 3);
  });

  testWidgets('Réessayer lit tout de suite et remplace la tentative prévue', (
    tester,
  ) async {
    await ouvrir(tester);
    await avancer(tester, const Duration(seconds: 5));
    await avancer(tester, const Duration(seconds: 10)); // 3 échecs, délai 20 s
    expect(carte.appels.length, 3);

    carte.enLigne = true;
    await tester.tap(find.text('Réessayer'));
    await tester.pump();
    expect(carte.appels.length, 4);
    expect(find.text('22.0 C'), findsOneWidget);

    // La tentative prévue dans 20 s est annulée : rythme normal de 5 s.
    await avancer(tester, const Duration(seconds: 5));
    expect(carte.appels.length, 5);
    await avancer(tester, const Duration(seconds: 15));
    expect(carte.appels.length, 8);
  });

  testWidgets('Rafraîchir après un échec sur des valeurs anciennes', (
    tester,
  ) async {
    carte = CarteSimulee(() => temps);
    temps = Duration.zero;
    carte.enLigne = true;
    await tester.pumpWidget(
      MaterialApp(home: SensorListPage(repository: carte)),
    );
    await tester.pump();

    carte.enLigne = false;
    await avancer(tester, const Duration(seconds: 5));
    await avancer(tester, const Duration(seconds: 5));
    expect(find.text('22.0 C'), findsOneWidget, reason: 'valeurs gardées');
    expect(
      find.text('Nouvelle tentative automatique dans 10 s'),
      findsOneWidget,
    );

    carte.enLigne = true;
    await tester.tap(find.byTooltip('Rafraîchir'));
    await tester.pump();
    expect(find.textContaining('Nouvelle tentative'), findsNothing);
    expect(find.textContaining('Mis à jour à'), findsOneWidget);
  });

  testWidgets('écran fermé : plus aucune lecture', (tester) async {
    await ouvrir(tester);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));

    await avancer(tester, const Duration(minutes: 5));
    expect(carte.appels.length, 1);
  });
}
