import 'dart:io';

import 'package:app/sensors/http_sensor_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('charge GET /api/sensors et décode les valeurs zéro et null', () async {
    final responseBytes = await File('../api/exemples/sensors_synthetique.json')
        .readAsBytes();
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url, Uri.parse('http://ttgo.test:8080/api/sensors'));
      return http.Response.bytes(
        responseBytes,
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);
    final repository = HttpSensorRepository(
      client: client,
      baseUri: Uri.parse('http://ttgo.test:8080'),
    );

    final readings = await repository.fetchSensors();

    expect(readings.map((reading) => reading.id), [1, 2, 3]);
    expect(readings.map((reading) => reading.value), [23.45, null, 0.0]);
    expect(readings.last.value, isA<double>());
    expect(readings.map((reading) => reading.unit), ['C', '%', '']);
    expect(readings.map((reading) => reading.uptimeMs), [12000, 12000, 12000]);
    expect(readings.first.name, 'temp_1');
    expect(readings.first.type, 'temperature');
  });
}
