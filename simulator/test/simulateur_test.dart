import 'dart:convert';
import 'dart:io';

import 'package:simulateur_ttgo/simulateur.dart';
import 'package:test/test.dart';

void main() {
  late Simulateur simulateur;
  late HttpClient client;
  late Uri base;
  late String exemple;

  setUp(() async {
    exemple = chargerExemple('../api/exemples/sensors_synthetique.json');
    simulateur = Simulateur(sensorsJson: exemple);
    final server = await simulateur.start(
      address: InternetAddress.loopbackIPv4,
      port: 0,
    );
    base = Uri.parse('http://127.0.0.1:${server.port}');
    client = HttpClient();
  });

  tearDown(() async {
    client.close(force: true);
    await simulateur.stop();
  });

  Future<(HttpClientResponse, String)> send(String method, String path) async {
    final request = await client.openUrl(method, base.resolve(path));
    final response = await request.close();
    final body = await utf8.decodeStream(response);
    return (response, body);
  }

  test('GET /api/sensors renvoie 200 et l’exemple synthétique', () async {
    final (response, body) = await send('GET', '/api/sensors');

    expect(response.statusCode, 200);
    expect(response.headers.contentType?.mimeType, 'application/json');
    expect(jsonDecode(body), jsonDecode(exemple));
  });

  test('la mesure null de l’exemple est conservée', () async {
    final (_, body) = await send('GET', '/api/sensors');
    final sensors = (jsonDecode(body) as Map)['sensors'] as List;

    final light = sensors.firstWhere((s) => s['name'] == 'light_1') as Map;
    expect(light.containsKey('value'), isTrue);
    expect(light['value'], isNull);
  });

  test('les en-têtes CORS du firmware sont présents', () async {
    final (response, _) = await send('GET', '/api/sensors');

    expect(response.headers.value('access-control-allow-origin'), '*');
    expect(
      response.headers.value('access-control-allow-methods'),
      'GET, POST, OPTIONS',
    );
    expect(
      response.headers.value('access-control-allow-headers'),
      'Content-Type',
    );
  });

  test('OPTIONS répond 204 comme le firmware', () async {
    final (response, body) = await send('OPTIONS', '/api/sensors');

    expect(response.statusCode, 204);
    expect(body, isEmpty);
  });

  test('une route inconnue répond 404 avec un message d’erreur', () async {
    final (response, body) = await send('GET', '/api/inconnue');

    expect(response.statusCode, 404);
    expect(jsonDecode(body), {'error': 'Route not found'});
  });

  test('chargerExemple refuse un fichier sans liste sensors', () {
    final dir = Directory.systemTemp.createTempSync('sim');
    addTearDown(() => dir.deleteSync(recursive: true));
    final fichier = File('${dir.path}/faux.json')..writeAsStringSync('{}');

    expect(() => chargerExemple(fichier.path), throwsFormatException);
  });
}
