import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'config/card_address_store.dart';

/// Composition réelle : client HTTP, stockage de l'adresse sur l'appareil
/// et adresse par défaut passée au lancement (`--dart-define=TTGO_URL=...`).
void main() {
  runApp(
    TtgoApp(
      addressStore: PreferencesCardAddressStore(SharedPreferencesAsync()),
      repositoryFor: TtgoApp.httpRepositories(http.Client()),
      defaultAddress: TtgoApp.addressFromEnvironment(),
    ),
  );
}
