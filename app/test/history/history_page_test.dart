import 'package:app/history/history_page.dart';
import 'package:app/sensors/sensor_history.dart';
import 'package:app/sensors/sensor_reading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

SensorReading reading(int id, String name, String unit, double value) =>
    SensorReading(
      id: id,
      name: name,
      type: 'test',
      unit: unit,
      value: value,
      uptimeMs: 0,
    );

DateTime at(int second) => DateTime(2026, 1, 1, 12, 0, second);

void main() {
  final temp = reading(1, 'temp_1', 'C', 20);
  final light = reading(2, 'light_1', '%', 50);

  SensorHistory historyWithGap() => SensorHistory()
    ..add([temp, light], at(1))
    ..addGap(at(2))
    ..add([temp, light], at(3));

  test('coupe chaque série au trou', () {
    final history = historyWithGap();

    expect(splitAtGaps(history.pointsFor(1)), hasLength(2));
    expect(splitAtGaps(history.pointsFor(2)), hasLength(2));
  });

  testWidgets('affiche deux séries avec unités et session', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HistoryPage(history: historyWithGap(), sensors: [temp, light]),
      ),
    );

    expect(find.text('Session en cours uniquement'), findsOneWidget);
    expect(find.text('temp_1 (C)'), findsOneWidget);
    expect(find.text('light_1 (%)'), findsOneWidget);
  });
}
