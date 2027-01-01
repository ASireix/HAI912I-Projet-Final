import 'package:http/http.dart' as http;

import '../api/api_client.dart';
import 'http_sensor_service.dart';
import 'sensor_decoder.dart';
import 'sensor_reading.dart';
import 'sensor_repository.dart';

class HttpSensorRepository implements SensorRepository {
  HttpSensorRepository({
    required http.Client client,
    required Uri baseUri,
    Duration timeout = ApiClient.defaultTimeout,
  }) : _service = HttpSensorService(
         ApiClient(client: client, baseUri: baseUri, timeout: timeout),
       );

  final HttpSensorService _service;

  /// Lève une `ApiException` : transport, délai, statut ou contenu.
  @override
  Future<List<SensorReading>> fetchSensors() async {
    return decodeSensorList(await _service.fetchSensors());
  }
}
