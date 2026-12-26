import 'package:app/sensors/sensor_list_page.dart';
import 'package:app/sensors/sensor_reading.dart';
import 'package:app/sensors/sensor_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class FakeSensorRepository implements SensorRepository {
  @override
  Future<List<SensorReading>> fetchSensors() async => const [
    SensorReading(
      id: 1,
      name: 'temp_1',
      type: 'temperature',
      unit: 'C',
      value: 23.45,
      uptimeMs: 12000,
    ),
    SensorReading(
      id: 2,
      name: 'light_1',
      type: 'light',
      unit: '%',
      value: null,
      uptimeMs: 12000,
    ),
  ];
}

void main() {
  testWidgets('affiche la valeur, l’unité et une mesure absente', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: SensorListPage(repository: FakeSensorRepository())),
    );
    await tester.pumpAndSettle();

    expect(find.text('temp_1'), findsOneWidget);
    expect(find.text('23.45 C'), findsOneWidget);
    expect(find.text('light_1'), findsOneWidget);
    expect(find.text('Mesure indisponible'), findsOneWidget);
  });
}
