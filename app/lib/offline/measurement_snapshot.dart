import '../sensors/sensor_reading.dart';

/// Dernière liste de mesures reçue d'une carte, avec sa date de réception.
///
/// La carte ne donne que le temps écoulé depuis son démarrage
/// (`SensorReading.uptimeMs`). [savedAt] est donc la date, côté application,
/// à laquelle la réponse a été reçue : c'est elle qu'on affiche pour dire
/// de quand datent les valeurs hors ligne.
class MeasurementSnapshot {
  const MeasurementSnapshot({required this.readings, required this.savedAt});

  final List<SensorReading> readings;
  final DateTime savedAt;

  /// Format stocké. Changer la structure impose d'incrémenter [version] :
  /// une copie d'un autre format est alors ignorée.
  static const version = 1;

  Map<String, Object?> toJson() => {
    'version': version,
    'saved_at': savedAt.toUtc().toIso8601String(),
    'sensors': [
      for (final r in readings)
        {
          'id': r.id,
          'name': r.name,
          'type': r.type,
          'unit': r.unit,
          'value': r.value,
          'timestamp': r.uptimeMs,
        },
    ],
  };

  /// Relit une copie. Renvoie `null` si elle est corrompue, incomplète ou
  /// d'un autre format : elle est alors traitée comme absente.
  static MeasurementSnapshot? tryFromJson(Object? json) {
    if (json case {
      'version': MeasurementSnapshot.version,
      'saved_at': final String savedAt,
      'sensors': final List<Object?> sensors,
    }) {
      final date = DateTime.tryParse(savedAt);
      if (date == null) return null;
      final readings = <SensorReading>[];
      for (final entry in sensors) {
        final reading = _reading(entry);
        if (reading == null) return null;
        readings.add(reading);
      }
      return MeasurementSnapshot(readings: readings, savedAt: date);
    }
    return null;
  }

  static SensorReading? _reading(Object? entry) {
    if (entry case {
      'id': final int id,
      'name': final String name,
      'type': final String type,
      'unit': final String unit,
      'value': final num? value,
      'timestamp': final int timestamp,
    }) {
      return SensorReading(
        id: id,
        name: name,
        type: type,
        unit: unit,
        value: value?.toDouble(),
        uptimeMs: timestamp,
      );
    }
    return null;
  }
}
