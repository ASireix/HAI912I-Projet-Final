import 'package:http/http.dart' as http;

import 'http_sensor_service.dart';
import 'sensor_reading.dart';
import 'sensor_repository.dart';

class HttpSensorRepository implements SensorRepository {
  HttpSensorRepository({required http.Client client, required Uri baseUri})
    : _service = HttpSensorService(client, baseUri);

  final HttpSensorService _service;

  @override
  Future<List<SensorReading>> fetchSensors() async {
    final payload = await _service.fetchSensors();
    if (payload case {'sensors': final List<Object?> sensors}) {
      return sensors.map(_decodeReading).toList(growable: false);
    }
    throw const FormatException('Réponse attendue avec une liste « sensors ».');
  }

  SensorReading _decodeReading(Object? entry) {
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
    throw const FormatException('Format de capteur invalide.');
  }
}
