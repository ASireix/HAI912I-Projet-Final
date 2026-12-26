import 'dart:convert';

import 'package:http/http.dart' as http;

class HttpSensorService {
  const HttpSensorService(this._client, this._baseUri);

  final http.Client _client;
  final Uri _baseUri;

  Future<Object?> fetchSensors() async {
    final uri = _baseUri.resolve('/api/sensors');
    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      throw http.ClientException(
        'GET /api/sensors : statut HTTP ${response.statusCode}',
        uri,
      );
    }

    return jsonDecode(utf8.decode(response.bodyBytes));
  }
}
