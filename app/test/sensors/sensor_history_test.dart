import 'package:app/sensors/sensor_history.dart';
import 'package:app/sensors/sensor_reading.dart';
import 'package:flutter_test/flutter_test.dart';

SensorReading reading(int id, double? value) => SensorReading(
  id: id,
  name: 'capteur_$id',
  type: 'temperature',
  unit: 'C',
  value: value,
  uptimeMs: 0,
);

DateTime at(int second) => DateTime.utc(2026, 1, 1, 0, 0, second);

List<double?> values(SensorHistory history, int id) =>
    history.pointsFor(id).map((point) => point.value).toList();

void main() {
  test('évince le point le plus ancien', () {
    final history = SensorHistory(maxPoints: 2);
    for (var i = 1; i <= 3; i++) {
      history.add([reading(1, i.toDouble())], at(i));
    }
    expect(values(history, 1), [2.0, 3.0]);
  });

  test('sépare les capteurs', () {
    final history = SensorHistory();
    history.add([reading(1, 20), reading(2, 50)], at(1));
    expect(values(history, 1), [20.0]);
    expect(values(history, 2), [50.0]);
  });

  test('marque un seul trou après une coupure', () {
    final history = SensorHistory();
    history.add([reading(1, 20)], at(1));
    history.addGap(at(2));
    history.addGap(at(3));
    history.add([reading(1, 21)], at(4));
    expect(values(history, 1), [20.0, null, 21.0]);
  });
}
