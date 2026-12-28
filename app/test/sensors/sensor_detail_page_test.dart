import 'package:app/sensors/sensor_detail_page.dart';
import 'package:app/sensors/sensor_list_page.dart';
import 'package:app/sensors/sensor_reading.dart';
import 'package:app/sensors/sensor_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class TwoSensorsRepository implements SensorRepository {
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
      value: 40,
      uptimeMs: 12000,
    ),
  ];
}

void main() {
  testWidgets('ouvre le détail du capteur sélectionné', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: SensorListPage(repository: TwoSensorsRepository())),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('light_1'));
    await tester.pumpAndSettle();

    expect(find.byType(SensorDetailPage), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('light'), findsOneWidget);
    expect(find.text('40.0'), findsOneWidget);
  });
}
