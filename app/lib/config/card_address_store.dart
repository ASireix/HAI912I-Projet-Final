import 'package:shared_preferences/shared_preferences.dart';

import 'card_address.dart';

/// Conserve l'adresse de la carte entre deux lancements.
abstract interface class CardAddressStore {
  /// Adresse enregistrée, ou `null` si aucune adresse valide n'est conservée.
  Future<Uri?> load();

  Future<void> save(Uri address);
}

/// Stockage sur l'appareil avec `shared_preferences`.
///
/// Fonctionne sur Android, iOS, Web et desktop. Une valeur enregistrée est
/// vérifiée à nouveau au chargement : une valeur illisible est ignorée.
class PreferencesCardAddressStore implements CardAddressStore {
  PreferencesCardAddressStore(this._preferences);

  static const key = 'card_address';

  final SharedPreferencesAsync _preferences;

  @override
  Future<Uri?> load() async {
    final stored = await _preferences.getString(key);
    if (stored == null) return null;
    return switch (parseCardAddress(stored)) {
      ValidCardAddress(:final uri) => uri,
      InvalidCardAddress() => null,
    };
  }

  @override
  Future<void> save(Uri address) =>
      _preferences.setString(key, address.toString());
}

/// Stockage en mémoire, pour les tests.
class MemoryCardAddressStore implements CardAddressStore {
  MemoryCardAddressStore([this.address]);

  Uri? address;

  @override
  Future<Uri?> load() async => address;

  @override
  Future<void> save(Uri address) async => this.address = address;
}
