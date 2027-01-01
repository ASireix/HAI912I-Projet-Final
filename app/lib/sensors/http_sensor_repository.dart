import 'package:http/http.dart' as http;

import 'http_sensor_service.dart';
import 'sensor_decoder.dart';
import 'sensor_reading.dart';
import 'sensor_repository.dart';

class HttpSensorRepository implements SensorRepository {
  HttpSensorRepository({required http.Client client, required Uri baseUri})
    : _service = HttpSensorService(client, baseUri);

  final HttpSensorService _service;

  /// Lève une `ApiDecodingException` si la réponse est inutilisable.
  @override
  Future<List<SensorReading>> fetchSensors() async {
    return decodeSensorList(await _service.fetchSensors());
  }
}
