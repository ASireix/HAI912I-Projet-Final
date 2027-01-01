import 'dart:convert';
import 'dart:io';

import 'package:app/api/api_decoding_exception.dart';
import 'package:app/sensors/http_sensor_repository.dart';
import 'package:app/sensors/sensor_decoder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Capteur valide au format du firmware, à abîmer dans chaque test.
Map<String, Object?> capteur() => {
  'id': 1,
  'name': 'temp_1',
  'type': 'temperature',
  'unit': 'C',
  'value': 23.45,
  'timestamp': 12000,
};

HttpSensorRepository repositoryRepondant(String body) {
  final client = MockClient(
    (_) async => http.Response.bytes(utf8.encode(body), 200),
  );
  addTearDown(client.close);
  return HttpSensorRepository(
    client: client,
    baseUri: Uri.parse('http://ttgo.test'),
  );
}

void main() {
  group('JSON mal formé', () {
    test('un corps tronqué lève MalformedJsonException', () {
      expect(
        repositoryRepondant('{"sensors": [').fetchSensors(),
        throwsA(isA<MalformedJsonException>()),
      );
    });

    test('un corps vide lève MalformedJsonException', () {
      expect(
        repositoryRepondant('').fetchSensors(),
        throwsA(isA<MalformedJsonException>()),
      );
    });
  });

  group('champ manquant', () {
    test('une réponse sans « sensors » lève MissingFieldException', () {
      expect(
        () => decodeSensorList({'capteurs': []}),
        throwsA(
          isA<MissingFieldException>().having((e) => e.path, 'path', 'sensors'),
        ),
      );
    });

    for (final champ in capteur().keys) {
      test('un capteur sans « $champ » indique le chemin du champ', () {
        final incomplet = capteur()..remove(champ);
        expect(
          () => decodeSensorList({
            'sensors': [capteur(), incomplet],
          }),
          throwsA(
            isA<MissingFieldException>().having(
              (e) => e.path,
              'path',
              'sensors[1].$champ',
            ),
          ),
        );
      });
    }
  });

  group('type inattendu', () {
    test('une racine qui n’est pas un objet est refusée', () {
      expect(
        () => decodeSensorList([capteur()]),
        throwsA(isA<UnexpectedTypeException>()),
      );
    });

    test('« sensors » qui n’est pas une liste est refusé', () {
      expect(
        () => decodeSensorList({'sensors': capteur()}),
        throwsA(
          isA<UnexpectedTypeException>().having(
            (e) => e.path,
            'path',
            'sensors',
          ),
        ),
      );
    });

    test('un capteur qui n’est pas un objet est refusé', () {
      expect(
        () => decodeSensorList({
          'sensors': [42],
        }),
        throwsA(
          isA<UnexpectedTypeException>().having(
            (e) => e.path,
            'path',
            'sensors[0]',
          ),
        ),
      );
    });

    final mauvaisTypes = <String, Object?>{
      'id': '1',
      'name': 7,
      'type': null,
      'unit': false,
      'value': '23.45',
      'timestamp': 12.5,
    };
    mauvaisTypes.forEach((champ, valeur) {
      test('« $champ » = ${jsonEncode(valeur)} est refusé', () {
        expect(
          () => decodeSensor(capteur()..[champ] = valeur),
          throwsA(
            isA<UnexpectedTypeException>()
                .having((e) => e.path, 'path', 'capteur.$champ')
                .having((e) => e.actual, 'actual', valeur),
          ),
        );
      });
    });
  });

  group('cas valides à ne pas confondre avec une erreur', () {
    test('une liste vide est décodée en liste vide', () {
      expect(decodeSensorList({'sensors': []}), isEmpty);
    });

    test('« value » à null est une mesure indisponible, pas une erreur', () {
      expect(decodeSensor(capteur()..['value'] = null).value, isNull);
    });

    test('« value » entière est convertie en réel', () {
      final reading = decodeSensor(capteur()..['value'] = 0);
      expect(reading.value, 0.0);
      expect(reading.value, isA<double>());
    });

    test('un champ inconnu est ignoré', () {
      expect(decodeSensor(capteur()..['extra'] = true).id, 1);
    });
  });

  group('réponses de référence', () {
    // Rejoue chaque réponse `sensors*.json` de `api/exemples` et, dès
    // qu'elles existent, des captures réelles de `api/captures` (A02).
    final fichiers = [
      for (final dossier in ['../api/exemples', '../api/captures'])
        if (Directory(dossier).existsSync())
          ...Directory(dossier).listSync().whereType<File>().where(
            (f) =>
                f.uri.pathSegments.last.startsWith('sensors') &&
                f.path.endsWith('.json'),
          ),
    ];

    test('au moins une réponse de référence est présente', () {
      expect(fichiers, isNotEmpty);
    });

    for (final fichier in fichiers) {
      test('${fichier.path} se décode sans erreur', () {
        final readings = decodeSensorList(
          jsonDecode(fichier.readAsStringSync()),
        );
        expect(readings, isNotEmpty);
      });
    }
  });
}
