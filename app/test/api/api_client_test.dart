import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app/api/api_client.dart';
import 'package:app/api/api_exception.dart';
import 'package:app/sensors/http_sensor_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final base = Uri.parse('http://ttgo.test');

ApiClient apiAvec(MockClientHandler handler, {Duration? timeout}) {
  final client = MockClient(handler);
  addTearDown(client.close);
  return ApiClient(
    client: client,
    baseUri: base,
    timeout: timeout ?? ApiClient.defaultTimeout,
  );
}

HttpSensorRepository depotAvec(MockClientHandler handler, {Duration? timeout}) {
  final client = MockClient(handler);
  addTearDown(client.close);
  return HttpSensorRepository(
    client: client,
    baseUri: base,
    timeout: timeout ?? ApiClient.defaultTimeout,
  );
}

http.Response json(Object body, int status) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

void main() {
  test('le délai par défaut est de 3 s', () {
    expect(ApiClient.defaultTimeout, const Duration(seconds: 3));
  });

  group('les quatre échecs remontent typés jusqu’au dépôt', () {
    test('transport : carte injoignable → TransportException', () {
      final depot = depotAvec(
        (request) async =>
            throw http.ClientException('Connection refused', request.url),
      );

      expect(
        depot.fetchSensors(),
        throwsA(
          isA<TransportException>().having(
            (e) => e.uri,
            'uri',
            base.resolve('/api/sensors'),
          ),
        ),
      );
    });

    test('délai : réponse trop lente → ApiTimeoutException', () async {
      final jamais = Completer<http.Response>();
      final depot = depotAvec(
        (_) => jamais.future,
        timeout: const Duration(milliseconds: 20),
      );

      await expectLater(
        depot.fetchSensors(),
        throwsA(
          isA<ApiTimeoutException>().having(
            (e) => e.timeout,
            'timeout',
            const Duration(milliseconds: 20),
          ),
        ),
      );
    });

    test('statut : 404 du firmware → HttpStatusException', () {
      final depot = depotAvec(
        (_) async => json({'error': 'Route not found'}, 404),
      );

      expect(
        depot.fetchSensors(),
        throwsA(
          isA<HttpStatusException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having((e) => e.isNotFound, 'isNotFound', isTrue)
              .having(
                (e) => e.serverMessage,
                'serverMessage',
                'Route not found',
              ),
        ),
      );
    });

    test('contenu : JSON mal formé → ApiDecodingException', () {
      final depot = depotAvec((_) async => http.Response('{"sensors": [', 200));

      expect(depot.fetchSensors(), throwsA(isA<MalformedJsonException>()));
    });

    test('contenu : champ manquant → ApiDecodingException', () {
      final depot = depotAvec((_) async => json({'capteurs': []}, 200));

      expect(depot.fetchSensors(), throwsA(isA<ApiDecodingException>()));
    });

    test('chaque échec est un ApiException', () async {
      final cas = <MockClientHandler>[
        (r) async => throw http.ClientException('coupure', r.url),
        (_) => Completer<http.Response>().future,
        (_) async => http.Response('', 500),
        (_) async => http.Response('pas du json', 200),
      ];
      final categories = <String>[];
      for (final handler in cas) {
        try {
          await depotAvec(
            handler,
            timeout: const Duration(milliseconds: 20),
          ).fetchSensors();
        } on ApiException catch (e) {
          // Le switch est exhaustif : une catégorie oubliée ne compile pas.
          categories.add(switch (e) {
            TransportException() => 'transport',
            ApiTimeoutException() => 'délai',
            HttpStatusException() => 'statut',
            ApiDecodingException() => 'contenu',
          });
        }
      }
      expect(categories, ['transport', 'délai', 'statut', 'contenu']);
    });
  });

  test(
    'avec le vrai client, une connexion refusée → TransportException',
    () async {
      // Réserve un port local puis le libère : personne n'y écoute.
      final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = socket.port;
      await socket.close();
      final client = http.Client();
      addTearDown(client.close);
      final api = ApiClient(
        client: client,
        baseUri: Uri.parse('http://127.0.0.1:$port'),
      );

      await expectLater(
        api.getJson('/api/sensors'),
        throwsA(isA<TransportException>()),
      );
    },
  );

  group('statut HTTP', () {
    test('400 du firmware est reconnu comme requête refusée', () {
      final api = apiAvec(
        (_) async => json({'error': 'value out of range [-50, 150]'}, 400),
      );

      expect(
        api.postJson('/api/threshold', {'value': 999}),
        throwsA(
          isA<HttpStatusException>()
              .having((e) => e.isBadRequest, 'isBadRequest', isTrue)
              .having(
                (e) => e.serverMessage,
                'serverMessage',
                'value out of range [-50, 150]',
              ),
        ),
      );
    });

    test('un corps d’erreur illisible laisse serverMessage à null', () {
      final api = apiAvec((_) async => http.Response('<html>', 503));

      expect(
        api.getJson('/api/sensors'),
        throwsA(
          isA<HttpStatusException>()
              .having((e) => e.statusCode, 'statusCode', 503)
              .having((e) => e.serverMessage, 'serverMessage', isNull),
        ),
      );
    });
  });

  group('requêtes envoyées', () {
    test('getJson vise la route sous l’adresse de la carte', () async {
      late http.Request recue;
      final api = apiAvec((request) async {
        recue = request;
        return json({'state': 'OFF'}, 200);
      });

      expect(await api.getJson('/api/led'), {'state': 'OFF'});
      expect(recue.method, 'GET');
      expect(recue.url, Uri.parse('http://ttgo.test/api/led'));
    });

    test('postJson envoie le corps en JSON', () async {
      late http.Request recue;
      final api = apiAvec((request) async {
        recue = request;
        return json({'state': 'ON', 'color': 'GREEN', 'mode': 'MANUAL'}, 200);
      });

      await api.postJson('/api/led', {'state': 'on'});

      expect(recue.method, 'POST');
      expect(recue.url.path, '/api/led');
      expect(recue.headers['content-type'], startsWith('application/json'));
      expect(jsonDecode(recue.body), {'state': 'on'});
    });

    test('un POST trop lent n’est pas renvoyé automatiquement', () async {
      var appels = 0;
      final api = apiAvec((_) {
        appels++;
        return Completer<http.Response>().future;
      }, timeout: const Duration(milliseconds: 20));

      await expectLater(
        api.postJson('/api/led', {'state': 'toggle'}),
        throwsA(isA<ApiTimeoutException>()),
      );
      expect(appels, 1);
    });
  });
}
