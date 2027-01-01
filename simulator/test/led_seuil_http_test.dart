import 'dart:convert';
import 'dart:io';

import 'package:simulateur_ttgo/simulateur.dart';
import 'package:test/test.dart';

/// Scénarios HTTP de A05 : lire l'état, le modifier, le relire, puis
/// vérifier que le seuil est conservé après un refus.
/// Statut et corps JSON attendus (comparaison profonde du corps).
Matcher reponse(int statut, Object corps) => isA<(int, Object?)>()
    .having((r) => r.$1, 'statut', statut)
    .having((r) => r.$2, 'corps', equals(corps));

void main() {
  late Simulateur simulateur;
  late HttpClient client;
  late Uri base;

  setUp(() async {
    simulateur = Simulateur(
      sensorsJson: chargerExemple('../api/exemples/sensors_synthetique.json'),
    );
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

  /// Envoie la requête et renvoie (statut, JSON décodé).
  Future<(int, Object?)> req(String method, String path,
      {String? texte, Object? corps}) async {
    final request = await client.openUrl(method, base.resolve(path));
    if (corps != null) {
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode(corps));
    } else if (texte != null) {
      request.write(texte);
    }
    final response = await request.close();
    final body = await utf8.decodeStream(response);
    expect(response.headers.value('access-control-allow-origin'), '*');
    expect(response.headers.contentType?.mimeType, 'application/json');
    return (response.statusCode, body.isEmpty ? null : jsonDecode(body));
  }

  test('LED : lire, commander, relire', () async {
    expect(await req('GET', '/api/led'),
        reponse(200, {'state': 'OFF', 'color': 'GREEN', 'mode': 'MANUAL'}));

    expect(await req('POST', '/api/led', corps: {'state': 'on'}),
        reponse(200, {'state': 'ON', 'color': 'GREEN', 'mode': 'MANUAL'}));
    expect(await req('POST', '/api/led/color', corps: {'color': 'RED'}),
        reponse(200, {'state': 'ON', 'color': 'RED', 'mode': 'MANUAL'}));

    expect(await req('GET', '/api/led'),
        reponse(200, {'state': 'ON', 'color': 'RED', 'mode': 'MANUAL'}));
  });

  test('une commande LED passe la carte en mode manuel', () async {
    await req('POST', '/api/threshold', corps: {'value': 20});
    expect((await req('GET', '/api/led')).$2, containsPair('mode', 'AUTO'));

    await req('POST', '/api/led', corps: {'state': 'toggle'});

    expect((await req('GET', '/api/led')).$2, containsPair('mode', 'MANUAL'));
    expect((await req('GET', '/api/threshold')).$2,
        containsPair('auto_mode', false));
  });

  test('seuil : lire, modifier, relire, puis refus sans changement', () async {
    final (_, initial) = await req('GET', '/api/threshold');
    expect(initial, containsPair('value', 25));

    final (statut, confirme) = await req('POST', '/api/threshold',
        corps: {'sensor_id': 1, 'value': 28, 'direction': 'above'});
    expect(statut, 200);
    expect(confirme, {
      'sensor_id': 1,
      'value': 28,
      'direction': 'above',
      'hysteresis': 0.5,
      'auto_mode': true,
    });
    expect((await req('GET', '/api/threshold')).$2, confirme);

    // Refus : valeur hors plage. La configuration confirmée reste en place.
    expect(await req('POST', '/api/threshold', corps: {'value': 200}),
        reponse(400, {'error': 'value out of range [-50, 150]'}));
    expect((await req('GET', '/api/threshold')).$2, confirme);

    // Refus : capteur inconnu.
    expect(
        await req('POST', '/api/threshold',
            corps: {'sensor_id': 7, 'value': 20}),
        reponse(404, {'error': 'Sensor not found'}));
    expect((await req('GET', '/api/threshold')).$2, confirme);
  });

  test('corps absent ou mal formé : 400 comme parseBody', () async {
    expect(await req('POST', '/api/led'),
        reponse(400, {'error': 'Missing JSON body'}));
    expect(await req('POST', '/api/threshold', texte: '{"value":'),
        reponse(400, {'error': 'Malformed JSON'}));
  });

  test('une méthode non prévue répond 404 Route not found', () async {
    expect(await req('POST', '/api/sensors', corps: {}),
        reponse(404, {'error': 'Route not found'}));
    expect(await req('DELETE', '/api/led'),
        reponse(404, {'error': 'Route not found'}));
  });

  test('GET /api/status reprend la LED et le seuil', () async {
    await req('POST', '/api/led/color', corps: {'color': 'BLUE'});

    final (statut, status) = await req('GET', '/api/status');
    expect(statut, 200);
    status as Map;
    expect(status['version'], '1.0.0');
    expect(status['uptime_ms'], greaterThanOrEqualTo(12000));
    expect(status['led'], containsPair('color', 'BLUE'));
    expect(status['threshold'], containsPair('sensor_id', 1));
  });

  group('événements hors application (/sim)', () {
    test('bouton gauche : la relecture montre LED inversée et mode manuel',
        () async {
      await req('POST', '/api/threshold', corps: {'value': 30});

      expect(await req('POST', '/sim/bouton', corps: {'bouton': 'gauche'}),
          reponse(200, {'state': 'ON', 'color': 'GREEN', 'mode': 'MANUAL'}));
      expect((await req('GET', '/api/led')).$2,
          {'state': 'ON', 'color': 'GREEN', 'mode': 'MANUAL'});
    });

    test('bouton droit : bascule le mode auto', () async {
      await req('POST', '/sim/bouton', corps: {'bouton': 'droit'});
      expect((await req('GET', '/api/led')).$2, containsPair('mode', 'AUTO'));
    });

    test('franchissement du seuil : la LED change sans commande', () async {
      await req('POST', '/api/threshold', corps: {'value': 25});
      expect((await req('GET', '/api/led')).$2, containsPair('state', 'OFF'));

      final (statut, capteur) =
          await req('POST', '/sim/capteur', corps: {'id': 1, 'value': 26});
      expect(statut, 200);
      expect(capteur, containsPair('value', 26));

      expect((await req('GET', '/api/led')).$2, containsPair('state', 'ON'));
      final (_, liste) = await req('GET', '/api/sensors');
      final temp = ((liste as Map)['sensors'] as List).first as Map;
      expect(temp['value'], 26);
      expect(temp['timestamp'], greaterThanOrEqualTo(12000));
    });

    test('entrées /sim invalides : 400', () async {
      expect(
          (await req('POST', '/sim/bouton', corps: {'bouton': 'x'})).$1, 400);
      expect((await req('POST', '/sim/capteur', corps: {'id': 1})).$1, 400);
      expect(
          (await req('POST', '/sim/capteur', corps: {'id': 9, 'value': 1})).$1,
          404);
    });
  });

  test('les incidents s’appliquent aussi aux commandes', () async {
    simulateur.incident = Incident.erreur;
    expect((await req('POST', '/api/led', corps: {'state': 'on'})).$1, 500);

    simulateur.incident = Incident.aucun;
    expect((await req('GET', '/api/led')).$2, containsPair('state', 'OFF'),
        reason: 'la commande refusée n’a rien changé');
  });
}
