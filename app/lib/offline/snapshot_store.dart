import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'measurement_snapshot.dart';

/// Conserve la dernière copie des mesures, séparément pour chaque carte.
///
/// Changer d'adresse ne montre jamais les mesures d'une autre carte.
abstract interface class SnapshotStore {
  /// Dernière copie de la carte [address], ou `null` si elle est absente
  /// ou illisible.
  Future<MeasurementSnapshot?> load(Uri address);

  /// Remplace la copie de la carte [address].
  Future<void> save(Uri address, MeasurementSnapshot snapshot);
}

/// Stockage sur l'appareil avec `shared_preferences`, une clé par adresse.
class PreferencesSnapshotStore implements SnapshotStore {
  PreferencesSnapshotStore(this._preferences);

  final SharedPreferencesAsync _preferences;

  /// Clé d'une carte, par exemple `snapshot:http://192.168.1.20`.
  static String keyFor(Uri address) => 'snapshot:$address';

  @override
  Future<MeasurementSnapshot?> load(Uri address) async {
    final stored = await _preferences.getString(keyFor(address));
    if (stored == null) return null;
    try {
      return MeasurementSnapshot.tryFromJson(jsonDecode(stored));
    } on FormatException {
      return null; // JSON illisible : copie absente
    }
  }

  @override
  Future<void> save(Uri address, MeasurementSnapshot snapshot) =>
      _preferences.setString(keyFor(address), jsonEncode(snapshot.toJson()));
}

/// Stockage en mémoire, pour les tests et les écrans sans persistance.
class MemorySnapshotStore implements SnapshotStore {
  final Map<Uri, MeasurementSnapshot> snapshots = {};

  @override
  Future<MeasurementSnapshot?> load(Uri address) async => snapshots[address];

  @override
  Future<void> save(Uri address, MeasurementSnapshot snapshot) async =>
      snapshots[address] = snapshot;
}
