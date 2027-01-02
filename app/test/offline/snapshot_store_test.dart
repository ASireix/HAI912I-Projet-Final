import 'dart:convert';

import 'package:app/offline/measurement_snapshot.dart';
import 'package:app/offline/snapshot_store.dart';
import 'package:app/sensors/sensor_reading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

final carteA = Uri.parse('http://192.168.1.20');
final carteB = Uri.parse('http://localhost:8080');
final recue = DateTime.utc(2027, 1, 2, 14, 30, 5);

MeasurementSnapshot copie({double? temperature = 23.45, DateTime? date}) =>
    MeasurementSnapshot(
      savedAt: date ?? recue,
      readings: [
        SensorReading(
          id: 1,
          name: 'temp_1',
          type: 'temperature',
          unit: 'C',
          value: temperature,
          uptimeMs: 12000,
        ),
        const SensorReading(
          id: 3,
          name: 'vibration_1',
          type: 'vibration',
          unit: '',
          value: 0,
          uptimeMs: 12000,
        ),
      ],
    );

/// Compare deux copies champ par champ (SensorReading n'a pas d'égalité).
Matcher egaleA(MeasurementSnapshot attendue) => isA<MeasurementSnapshot>()
    .having((s) => s.savedAt, 'savedAt', attendue.savedAt)
    .having((s) => s.toJson(), 'toJson', attendue.toJson());

void main() {
  late SharedPreferencesAsync preferences;
  late PreferencesSnapshotStore store;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    preferences = SharedPreferencesAsync();
    store = PreferencesSnapshotStore(preferences);
  });

  group('écriture et lecture', () {
    test('aucune copie : load renvoie null', () async {
      expect(await store.load(carteA), isNull);
    });

    test(
      'une copie enregistrée est relue avec ses valeurs et sa date',
      () async {
        await store.save(carteA, copie());

        // Nouveau store : la relecture passe bien par le stockage.
        final relue = await PreferencesSnapshotStore(preferences).load(carteA);
        expect(relue, egaleA(copie()));
        expect(relue!.readings.map((r) => r.name), ['temp_1', 'vibration_1']);
        expect(relue.readings.first.uptimeMs, 12000);
      },
    );

    test('une mesure null reste null, zéro reste zéro', () async {
      await store.save(carteA, copie(temperature: null));

      final relue = await store.load(carteA);
      expect(relue!.readings.map((r) => r.value), [null, 0.0]);
    });

    test('la date est relue au même instant', () async {
      final locale = DateTime(2027, 1, 2, 15, 30, 5);
      await store.save(carteA, copie(date: locale));

      final relue = await store.load(carteA);
      expect(relue!.savedAt.isAtSameMomentAs(locale), isTrue);
    });

    test('une nouvelle copie remplace la précédente', () async {
      await store.save(carteA, copie(temperature: 20));
      await store.save(carteA, copie(temperature: 21));

      final relue = await store.load(carteA);
      expect(relue!.readings.first.value, 21);
    });

    test('une liste vide est conservée', () async {
      await store.save(
        carteA,
        MeasurementSnapshot(readings: const [], savedAt: recue),
      );

      expect((await store.load(carteA))!.readings, isEmpty);
    });
  });

  group('changement d’adresse', () {
    test('chaque carte a sa propre copie', () async {
      await store.save(carteA, copie(temperature: 20));
      await store.save(carteB, copie(temperature: 30));

      expect((await store.load(carteA))!.readings.first.value, 20);
      expect((await store.load(carteB))!.readings.first.value, 30);
    });

    test('une autre adresse ne reçoit pas la copie d’une carte', () async {
      await store.save(carteA, copie());

      expect(await store.load(carteB), isNull);
    });

    test('la clé dépend de l’adresse', () {
      expect(
        PreferencesSnapshotStore.keyFor(carteA),
        'snapshot:http://192.168.1.20',
      );
    });
  });

  group('copie corrompue traitée comme absente', () {
    Map<String, Object?> valide() =>
        jsonDecode(jsonEncode(copie().toJson())) as Map<String, Object?>;

    final cas = <String, Object Function(Map<String, Object?>)>{
      'JSON tronqué': (_) => '{"version": 1, "sensors": [',
      'texte quelconque': (_) => 'bonjour',
      'liste au lieu d’un objet': (_) => '[]',
      'version inconnue': (j) => jsonEncode(j..['version'] = 2),
      'date absente': (j) => jsonEncode(j..remove('saved_at')),
      'date illisible': (j) => jsonEncode(j..['saved_at'] = 'hier'),
      'sensors absent': (j) => jsonEncode(j..remove('sensors')),
      'capteur sans value': (j) {
        ((j['sensors'] as List).first as Map).remove('value');
        return jsonEncode(j);
      },
      'id en texte': (j) {
        ((j['sensors'] as List).first as Map)['id'] = '1';
        return jsonEncode(j);
      },
    };
    cas.forEach((nom, abimer) {
      test('$nom → null', () async {
        await preferences.setString(
          PreferencesSnapshotStore.keyFor(carteA),
          abimer(valide()) as String,
        );

        expect(await store.load(carteA), isNull);
      });
    });

    test('une copie corrompue est remplacée par la suivante', () async {
      await preferences.setString(
        PreferencesSnapshotStore.keyFor(carteA),
        'corrompu',
      );
      await store.save(carteA, copie());

      expect(await store.load(carteA), egaleA(copie()));
    });
  });

  test('MemorySnapshotStore sépare aussi les cartes', () async {
    final memoire = MemorySnapshotStore();
    await memoire.save(carteA, copie());

    expect(await memoire.load(carteA), isNotNull);
    expect(await memoire.load(carteB), isNull);
  });
}
