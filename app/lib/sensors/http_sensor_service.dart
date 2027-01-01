import '../api/api_client.dart';

/// Routes capteurs de la TTGO. Les échecs sont des `ApiException`.
class HttpSensorService {
  const HttpSensorService(this._api);

  final ApiClient _api;

  Future<Object?> fetchSensors() => _api.getJson('/api/sensors');
}
