import 'package:app/config/card_address.dart';
import 'package:app/config/card_address_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  group('adresses valides, normalisées', () {
    final cas = {
      '192.168.1.20': 'http://192.168.1.20',
      'http://192.168.1.20': 'http://192.168.1.20',
      'http://192.168.1.20/': 'http://192.168.1.20',
      '  http://192.168.1.20  ': 'http://192.168.1.20',
      'localhost:8080': 'http://localhost:8080',
      'http://10.0.2.2:8080': 'http://10.0.2.2:8080',
      'HTTP://TTGO.local': 'http://ttgo.local',
      'https://ttgo.example.org': 'https://ttgo.example.org',
      'http://[::1]:8080': 'http://[::1]:8080',
    };
    cas.forEach((saisie, attendu) {
      test('« $saisie » → $attendu', () {
        final result = parseCardAddress(saisie);
        expect(result, isA<ValidCardAddress>());
        expect((result as ValidCardAddress).uri.toString(), attendu);
      });
    });
  });

  group('adresses invalides, avec un message', () {
    final cas = {
      '': 'Saisissez',
      '   ': 'Saisissez',
      '192.168.1 .20': 'espace',
      'ftp://192.168.1.20': 'http:// ou https://',
      'http://': 'IP ou le nom',
      'http://192.168.1.20/api/sensors': 'sans chemin',
      'http://192.168.1.20?x=1': 'sans chemin',
      'http://user@192.168.1.20': 'sans chemin',
      '192.168.1.300': 'invalide',
      '192.168.1': 'invalide',
      'ttgo_carte': 'invalide',
      'http://192.168.1.20:0': 'port',
      'http://192.168.1.20:99999': 'port',
    };
    cas.forEach((saisie, extrait) {
      test('« $saisie » est refusée', () {
        final result = parseCardAddress(saisie);
        expect(result, isA<InvalidCardAddress>());
        expect((result as InvalidCardAddress).message, contains(extrait));
      });
    });
  });

  group('PreferencesCardAddressStore', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test('rien d’enregistré : load renvoie null', () async {
      final store = PreferencesCardAddressStore(SharedPreferencesAsync());
      expect(await store.load(), isNull);
    });

    test('une adresse enregistrée est relue par un nouveau store', () async {
      await PreferencesCardAddressStore(SharedPreferencesAsync())
          .save(Uri.parse('http://192.168.1.20:8080'));

      final relue = await PreferencesCardAddressStore(SharedPreferencesAsync())
          .load();
      expect(relue, Uri.parse('http://192.168.1.20:8080'));
    });

    test('une valeur enregistrée invalide est ignorée', () async {
      final preferences = SharedPreferencesAsync();
      await preferences.setString(
        PreferencesCardAddressStore.key,
        'pas une adresse',
      );

      expect(await PreferencesCardAddressStore(preferences).load(), isNull);
    });
  });
}
