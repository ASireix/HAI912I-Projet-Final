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

  Future<(HttpClientResponse, String)> send(
    String method,
    String path, {
    Object? corps,
  }) async {
    final request = await client.openUrl(method, base.resolve(path));
    if (corps != null) request.write(jsonEncode(corps));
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

  group('détail d’un capteur (GET /api/sensor)', () {
    test('un identifiant connu renvoie le capteur de l’exemple', () async {
      final (response, body) = await send('GET', '/api/sensor?id=2');

      expect(response.statusCode, 200);
      expect(response.headers.value('access-control-allow-origin'), '*');
      final attendu = ((jsonDecode(exemple) as Map)['sensors'] as List)[1];
      expect(jsonDecode(body), attendu);
    });

    test('sans id : 400 Missing parameter: id', () async {
      final (response, body) = await send('GET', '/api/sensor');

      expect(response.statusCode, 400);
      expect(jsonDecode(body), {'error': 'Missing parameter: id'});
    });

    for (final id in ['99', 'abc']) {
      test('id=$id : 404 Sensor not found', () async {
        final (response, body) = await send('GET', '/api/sensor?id=$id');

        expect(response.statusCode, 404);
        expect(jsonDecode(body), {'error': 'Sensor not found'});
      });
    }
  });

  group('incidents', () {
    test('delai : la réponse normale arrive après l’attente', () async {
      simulateur
        ..incident = Incident.delai
        ..delai = const Duration(milliseconds: 300);
      final chrono = Stopwatch()..start();

      final (response, body) = await send('GET', '/api/sensors');

      expect(chrono.elapsedMilliseconds, greaterThanOrEqualTo(300));
      expect(response.statusCode, 200);
      expect(jsonDecode(body), jsonDecode(exemple));
    });

    test('erreur : 500 avec un message JSON', () async {
      simulateur.incident = Incident.erreur;

      final (response, body) = await send('GET', '/api/sensor?id=1');

      expect(response.statusCode, 500);
      expect(response.headers.value('access-control-allow-origin'), '*');
      expect(jsonDecode(body), {'error': 'Simulated failure'});
    });

    test('json_invalide : 200 avec un corps tronqué', () async {
      simulateur.incident = Incident.jsonInvalide;

      final (response, body) = await send('GET', '/api/sensors');

      expect(response.statusCode, 200);
      expect(() => jsonDecode(body), throwsFormatException);
    });

    test('indisponible : connexion fermée sans réponse', () async {
      simulateur.incident = Incident.indisponible;

      await expectLater(send('GET', '/api/sensors'), throwsA(anything));
    });

    test('OPTIONS n’est pas touché par l’incident', () async {
      simulateur.incident = Incident.indisponible;

      final (response, _) = await send('OPTIONS', '/api/sensors');

      expect(response.statusCode, 204);
    });
  });

  group('pilotage par /sim/incident', () {
    test('GET renvoie l’incident en cours', () async {
      final (response, body) = await send('GET', '/sim/incident');

      expect(response.statusCode, 200);
      expect(jsonDecode(body), {'incident': 'aucun', 'delai_ms': 5000});
    });

    test('POST change l’incident, puis aucun rétablit la carte', () async {
      var (response, body) = await send(
        'POST',
        '/sim/incident',
        corps: {'incident': 'erreur'},
      );
      expect(response.statusCode, 200);
      expect(jsonDecode(body), {'incident': 'erreur', 'delai_ms': 5000});
      expect((await send('GET', '/api/sensors')).$1.statusCode, 500);

      (response, _) = await send(
        'POST',
        '/sim/incident',
        corps: {'incident': 'aucun'},
      );
      expect(response.statusCode, 200);
      expect((await send('GET', '/api/sensors')).$1.statusCode, 200);
    });

    test('POST règle le délai', () async {
      final (_, body) = await send(
        'POST',
        '/sim/incident',
        corps: {'incident': 'delai', 'delai_ms': 1200},
      );

      expect(jsonDecode(body), {'incident': 'delai', 'delai_ms': 1200});
      expect(simulateur.delai, const Duration(milliseconds: 1200));
    });

    test('la route de pilotage répond même quand la carte est indisponible',
        () async {
      simulateur.incident = Incident.indisponible;

      final (response, _) = await send('GET', '/sim/incident');

      expect(response.statusCode, 200);
    });

    for (final corps in <Object>[
      {'incident': 'panne'},
      {'incident': 'delai', 'delai_ms': -1},
      {'autre': true},
    ]) {
      test('POST ${jsonEncode(corps)} est refusé sans rien changer', () async {
        final (response, _) = await send('POST', '/sim/incident', corps: corps);

        expect(response.statusCode, 400);
        expect(simulateur.incident, Incident.aucun);
        expect(simulateur.delai, const Duration(seconds: 5));
      });
    }
  });
}
