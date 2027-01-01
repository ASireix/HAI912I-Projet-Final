import '../api/api_decoding_exception.dart';
import 'sensor_reading.dart';

/// Décode le corps de `GET /api/sensors` (voir `api/contrat.md`).
///
/// Lève une [ApiDecodingException] typée au premier défaut rencontré.
/// Une liste vide est une réponse valide : l'écran affiche « Aucun capteur ».
List<SensorReading> decodeSensorList(Object? payload) {
  final root = _expectMap(payload, 'réponse');
  final sensors = _require(root, 'sensors', 'réponse');
  if (sensors is! List) {
    throw UnexpectedTypeException('sensors', 'liste', sensors);
  }
  return [
    for (var i = 0; i < sensors.length; i++)
      decodeSensor(sensors[i], path: 'sensors[$i]'),
  ];
}

/// Décode un objet capteur, tel que renvoyé par `GET /api/sensor?id=<n>`.
SensorReading decodeSensor(Object? json, {String path = 'capteur'}) {
  final map = _expectMap(json, path);
  return SensorReading(
    id: _field<int>(map, 'id', path, 'entier'),
    name: _field<String>(map, 'name', path, 'texte'),
    type: _field<String>(map, 'type', path, 'texte'),
    unit: _field<String>(map, 'unit', path, 'texte'),
    // `null` est une mesure indisponible : la clé doit exister, la valeur
    // peut être nulle.
    value: _field<num?>(map, 'value', path, 'nombre ou null')?.toDouble(),
    uptimeMs: _field<int>(map, 'timestamp', path, 'entier'),
  );
}

Map<String, Object?> _expectMap(Object? json, String path) {
  if (json is Map<String, Object?>) return json;
  throw UnexpectedTypeException(path, 'objet', json);
}

Object? _require(Map<String, Object?> map, String key, String path) {
  if (!map.containsKey(key)) {
    throw MissingFieldException(path == 'réponse' ? key : '$path.$key');
  }
  return map[key];
}

T _field<T>(
  Map<String, Object?> map,
  String key,
  String path,
  String expected,
) {
  final value = _require(map, key, path);
  if (value is T) return value;
  throw UnexpectedTypeException('$path.$key', expected, value);
}
