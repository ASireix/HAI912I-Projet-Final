import 'dart:async';

import 'package:app/sensors/sensor_list_page.dart';
import 'package:app/sensors/sensor_reading.dart';
import 'package:app/sensors/sensor_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class FakeSensorRepository implements SensorRepository {
  FakeSensorRepository(this.answer);

  final Future<List<SensorReading>> Function() answer;

  @override
  Future<List<SensorReading>> fetchSensors() => answer();
}

SensorReading reading(String name, String type, double? value) => SensorReading(
  id: 1,
  name: name,
  type: type,
  unit: 'C',
  value: value,
  uptimeMs: 12000,
);

Future<void> show(
  WidgetTester tester,
  Future<List<SensorReading>> Function() answer,
) => tester.pumpWidget(
  MaterialApp(home: SensorListPage(repository: FakeSensorRepository(answer))),
);

void main() {
  testWidgets('affiche la valeur, l’unité et une mesure absente', (
    tester,
  ) async {
    await show(
      tester,
      () async => [
        reading('temp_1', 'temperature', 23.45),
        reading('light_1', 'light', null),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.text('23.45 C'), findsOneWidget);
    expect(find.text('Mesure indisponible'), findsOneWidget);
  });

  testWidgets('affiche le chargement', (tester) async {
    final pending = Completer<List<SensorReading>>();
    await show(tester, () => pending.future);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('affiche une erreur puis réessaie', (tester) async {
    var calls = 0;
    await show(tester, () async {
      calls++;
      if (calls == 1) throw Exception('hors ligne');
      return [reading('temp_1', 'temperature', 20)];
    });
    await tester.pumpAndSettle();
    expect(find.text('Impossible de lire les capteurs'), findsOneWidget);

    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('temp_1'), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('affiche une liste vide', (tester) async {
    await show(tester, () async => []);
    await tester.pumpAndSettle();

    expect(find.text('Aucun capteur'), findsOneWidget);
  });

  testWidgets('affiche un type inconnu avec une icône générique', (
    tester,
  ) async {
    await show(tester, () async => [reading('p_1', 'pression', 1)]);
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.sensors), findsOneWidget);
  });
}
