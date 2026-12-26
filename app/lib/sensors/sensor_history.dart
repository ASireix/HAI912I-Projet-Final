import 'sensor_reading.dart';

class HistoryPoint {
  const HistoryPoint(this.time, this.value);

  final DateTime time;

  /// null représente un trou (coupure ou mesure indisponible).
  final double? value;
}

/// Historique de la session, gardé en mémoire.
class SensorHistory {
  /// 150 points couvrent environ 5 minutes à une lecture toutes les 2 s.
  SensorHistory({this.maxPoints = 150}) : assert(maxPoints > 0);

  final int maxPoints;
  final Map<int, List<HistoryPoint>> _series = {};

  void add(List<SensorReading> readings, DateTime time) {
    for (final reading in readings) {
      _append(reading.id, HistoryPoint(time, reading.value));
    }
  }

  void addGap(DateTime time) {
    for (final id in _series.keys) {
      _append(id, HistoryPoint(time, null));
    }
  }

  List<HistoryPoint> pointsFor(int sensorId) =>
      List.unmodifiable(_series[sensorId] ?? const <HistoryPoint>[]);

  void _append(int id, HistoryPoint point) {
    final points = _series.putIfAbsent(id, () => []);
    // Un seul point vide suffit pour marquer un trou.
    if (point.value == null && points.isNotEmpty && points.last.value == null) {
      return;
    }
    points.add(point);
    if (points.length > maxPoints) points.removeAt(0);
  }
}
