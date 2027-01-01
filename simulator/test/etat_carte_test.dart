import 'package:simulateur_ttgo/etat_carte.dart';
import 'package:test/test.dart';

EtatCarte carte({Object? temperature = 23.45}) => EtatCarte([
      {
        'id': 1,
        'name': 'temp_1',
        'type': 'temperature',
        'unit': 'C',
        'value': temperature,
        'timestamp': 12000,
      },
      {
        'id': 2,
        'name': 'light_1',
        'type': 'light',
        'unit': '%',
        'value': 40,
        'timestamp': 12000,
      },
    ]);

Matcher erreur(int statut, String message) => throwsA(
      isA<ErreurApi>()
          .having((e) => e.statut, 'statut', statut)
          .having((e) => e.message, 'message', message),
    );

void main() {
  test('valeurs au démarrage identiques au firmware', () {
    final c = carte();
    expect(c.led(), {'state': 'OFF', 'color': 'GREEN', 'mode': 'MANUAL'});
    expect(c.seuil(), {
      'sensor_id': 1,
      'value': 25,
      'direction': 'above',
      'hysteresis': 0.5,
      'auto_mode': false,
    });
  });

  group('POST /api/led', () {
    test('on, off et toggle, sans tenir compte de la casse', () {
      final c = carte();
      expect(c.commanderLed({'state': 'ON'})['state'], 'ON');
      expect(c.commanderLed({'state': 'off'})['state'], 'OFF');
      expect(c.commanderLed({'state': 'Toggle'})['state'], 'ON');
      expect(c.commanderLed({'state': 'toggle'})['state'], 'OFF');
    });

    test('passe en mode manuel', () {
      final c = carte()..changerSeuil({'value': 30});
      expect(c.modeAuto, isTrue);

      expect(c.commanderLed({'state': 'on'})['mode'], 'MANUAL');
      expect(c.seuil()['auto_mode'], isFalse);
    });

    test('state absent ou invalide est refusé sans rien changer', () {
      final c = carte();
      expect(() => c.commanderLed({}), erreur(400, 'Missing field: state'));
      expect(() => c.commanderLed([]), erreur(400, 'Missing field: state'));
      expect(
        () => c.commanderLed({'state': 'blink'}),
        erreur(400, 'state must be on, off or toggle'),
      );
      expect(c.led(), {'state': 'OFF', 'color': 'GREEN', 'mode': 'MANUAL'});
    });
  });

  group('POST /api/led/color', () {
    test('change la couleur sans toucher à l’état ni au mode', () {
      final c = carte()..changerSeuil({'value': 30});

      expect(c.changerCouleur({'color': 'blue'}), {
        'state': 'OFF',
        'color': 'BLUE',
        'mode': 'AUTO',
      });
    });

    test('une couleur inconnue est refusée', () {
      expect(
        () => carte().changerCouleur({'color': 'PINK'}),
        erreur(400, 'color must be RED, GREEN or BLUE'),
      );
    });
  });

  group('POST /api/threshold', () {
    test('remplace le seuil et active le mode auto par défaut', () {
      final c = carte();

      expect(
        c.changerSeuil({'sensor_id': 2, 'value': 60, 'direction': 'BELOW'}),
        {
          'sensor_id': 2,
          'value': 60,
          'direction': 'below',
          'hysteresis': 0.5,
          'auto_mode': true,
        },
      );
    });

    test('enabled:false enregistre le seuil sans mode auto', () {
      final c = carte();
      expect(c.changerSeuil({'value': 10, 'enabled': false})['auto_mode'],
          isFalse);
      expect(c.seuilValeur, 10);
    });

    test('sensor_id et direction absents gardent les valeurs actuelles', () {
      final c = carte()
        ..changerSeuil({'sensor_id': 2, 'value': 60, 'direction': 'below'});

      final s = c.changerSeuil({'value': 70});
      expect(s['sensor_id'], 2);
      expect(s['direction'], 'below');
    });

    test('les bornes -50 et 150 sont acceptées', () {
      final c = carte();
      expect(c.changerSeuil({'value': -50})['value'], -50);
      expect(c.changerSeuil({'value': 150})['value'], 150);
      expect(c.changerSeuil({'value': 22.5})['value'], 22.5);
    });

    final refus = <String, (Object?, int, String)>{
      'value absente': (
        {'sensor_id': 1},
        400,
        'Missing or invalid field: value'
      ),
      'value texte': ({'value': '25'}, 400, 'Missing or invalid field: value'),
      'capteur inconnu': (
        {'sensor_id': 9, 'value': 25},
        404,
        'Sensor not found'
      ),
      'value trop basse': (
        {'value': -50.5},
        400,
        'value out of range [-50, 150]'
      ),
      'value trop haute': (
        {'value': 151},
        400,
        'value out of range [-50, 150]'
      ),
      'direction inconnue': (
        {'value': 25, 'direction': 'up'},
        400,
        'direction must be above or below'
      ),
    };
    refus.forEach((cas, attendu) {
      final (corps, statut, message) = attendu;
      test('$cas : $statut et configuration précédente conservée', () {
        final c = carte()
          ..changerSeuil({'sensor_id': 1, 'value': 30, 'enabled': false});
        final avant = c.seuil();

        expect(() => c.changerSeuil(corps), erreur(statut, message));
        expect(c.seuil(), avant);
      });
    });

    test('le capteur est vérifié avant la plage, comme le firmware', () {
      expect(
        () => carte().changerSeuil({'sensor_id': 9, 'value': 999}),
        erreur(404, 'Sensor not found'),
      );
    });
  });

  group('mode auto et hystérésis', () {
    test('la LED est réévaluée dès l’envoi du seuil', () {
      // 23,45 °C < 30 - 0,5 : LED éteinte en mode « above ».
      final c = carte()..commanderLed({'state': 'on'});
      expect(c.changerSeuil({'value': 30}), containsPair('auto_mode', true));
      expect(c.ledAllumee, isFalse);
    });

    test('franchir le seuil allume puis éteint la LED', () {
      final c = carte()..changerSeuil({'value': 25});

      c.changerMesure(1, 25.6, uptimeMs: 14000);
      expect(c.led()['state'], 'ON');
      c.changerMesure(1, 24.6, uptimeMs: 16000);
      expect(c.led()['state'], 'ON', reason: 'dans la zone morte');
      c.changerMesure(1, 24.4, uptimeMs: 18000);
      expect(c.led()['state'], 'OFF');
    });

    test('une mesure null ne change pas la LED', () {
      final c = carte()..changerSeuil({'value': 20});
      expect(c.ledAllumee, isTrue);

      c.changerMesure(1, null, uptimeMs: 14000);
      expect(c.ledAllumee, isTrue);
      expect(c.capteur(1)!['value'], isNull);
    });

    test('en mode manuel, une mesure ne change pas la LED', () {
      final c = carte();
      c.changerMesure(1, 100, uptimeMs: 14000);
      expect(c.ledAllumee, isFalse);
    });

    test('une mesure met à jour le timestamp de tous les capteurs', () {
      final c = carte()..changerMesure(1, 21.237, uptimeMs: 14000);
      expect(c.capteur(1)!['value'], 21.24);
      expect(c.capteurs.map((s) => s['timestamp']), [14000, 14000]);
    });

    for (final (valeur, seuil, auDessus, actuelle, attendu) in [
      (26.0, 25.0, true, false, true),
      (25.5, 25.0, true, false, false),
      (24.0, 25.0, true, true, false),
      (24.0, 25.0, false, false, true),
      (26.0, 25.0, false, true, false),
      (25.2, 25.0, false, true, true),
    ]) {
      test(
          'deciderLed($valeur, seuil $seuil, '
          '${auDessus ? 'above' : 'below'}, LED $actuelle) = $attendu', () {
        expect(
          deciderLed(actuelle, valeur, seuil, auDessus: auDessus),
          attendu,
        );
      });
    }
  });

  group('boutons de la carte', () {
    test('bouton gauche : inverse la LED et passe en manuel', () {
      final c = carte()..changerSeuil({'value': 20});
      expect(c.led(), containsPair('mode', 'AUTO'));

      c.boutonGauche();
      expect(c.led(), {'state': 'OFF', 'color': 'GREEN', 'mode': 'MANUAL'});
    });

    test('bouton droit : bascule le mode auto et réévalue la LED', () {
      final c = carte()..changerSeuil({'value': 20, 'enabled': false});
      expect(c.ledAllumee, isFalse);

      c.boutonDroit();
      expect(c.led(), {'state': 'ON', 'color': 'GREEN', 'mode': 'AUTO'});
      c.boutonDroit();
      expect(c.led()['mode'], 'MANUAL');
    });
  });
}
