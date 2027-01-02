import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'config/card_address.dart';
import 'config/card_address_page.dart';
import 'config/card_address_store.dart';
import 'navigation/home_shell.dart';
import 'sensors/http_sensor_repository.dart';
import 'sensors/sensor_list_page.dart';
import 'sensors/sensor_repository.dart';

/// Crée le dépôt de capteurs pour une adresse de carte.
typedef SensorRepositoryFactory = SensorRepository Function(Uri address);

/// Application TTGO : choisit l'adresse de la carte, puis affiche les
/// mesures lues sur cette adresse.
///
/// Les dépendances sont injectées pour que les tests remplacent le réseau
/// et le stockage (voir `main.dart` pour la composition réelle).
class TtgoApp extends StatelessWidget {
  const TtgoApp({
    super.key,
    required this.addressStore,
    required this.repositoryFor,
    this.defaultAddress,
    this.clock = DateTime.now,
  });

  final CardAddressStore addressStore;
  final SensorRepositoryFactory repositoryFor;

  /// Horloge de l'application, remplacée dans les tests pour dater les
  /// mesures de façon déterministe.
  final DateTime Function() clock;

  /// Adresse utilisée quand aucune n'est enregistrée, par exemple fournie
  /// au lancement par `--dart-define=TTGO_URL=http://localhost:8080`.
  final Uri? defaultAddress;

  /// Dépôt HTTP réel, partagé par toutes les adresses.
  static SensorRepositoryFactory httpRepositories(http.Client client) =>
      (address) => HttpSensorRepository(client: client, baseUri: address);

  /// Lit `--dart-define=TTGO_URL=...`, ignoré s'il est absent ou invalide.
  static Uri? addressFromEnvironment() {
    const value = String.fromEnvironment('TTGO_URL');
    return switch (parseCardAddress(value)) {
      ValidCardAddress(:final uri) => uri,
      InvalidCardAddress() => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TTGO',
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      home: _AppRoot(
        addressStore: addressStore,
        repositoryFor: repositoryFor,
        defaultAddress: defaultAddress,
        clock: clock,
      ),
    );
  }
}

class _AppRoot extends StatefulWidget {
  const _AppRoot({
    required this.addressStore,
    required this.repositoryFor,
    required this.defaultAddress,
    required this.clock,
  });

  final CardAddressStore addressStore;
  final SensorRepositoryFactory repositoryFor;
  final Uri? defaultAddress;
  final DateTime Function() clock;

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> {
  bool _loading = true;
  Uri? _address;
  SensorRepository? _repository;

  @override
  void initState() {
    super.initState();
    _loadAddress();
  }

  Future<void> _loadAddress() async {
    Uri? address;
    try {
      address = await widget.addressStore.load();
    } catch (_) {
      // Stockage illisible : l'utilisateur saisit l'adresse.
    }
    if (!mounted) return;
    _use(address ?? widget.defaultAddress);
  }

  void _use(Uri? address) {
    setState(() {
      _loading = false;
      _address = address;
      _repository = address == null ? null : widget.repositoryFor(address);
    });
  }

  Future<void> _changeAddress() async {
    final address = await Navigator.of(context).push<Uri>(
      MaterialPageRoute(
        builder: (context) => CardAddressPage(
          store: widget.addressStore,
          initialAddress: _address,
          onSaved: (uri) => Navigator.of(context).pop(uri),
        ),
      ),
    );
    if (address != null && mounted) _use(address);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final address = _address;
    final repository = _repository;
    if (address == null || repository == null) {
      // Premier lancement : aucune adresse connue.
      return CardAddressPage(store: widget.addressStore, onSaved: _use);
    }

    return HomeShell(
      measures: SensorListPage(
        // Nouvelle adresse : nouvel écran, sans mesures de l'ancienne carte.
        key: ValueKey(address),
        repository: repository,
        now: widget.clock,
        actions: [
          IconButton(
            tooltip: 'Adresse de la carte ($address)',
            icon: const Icon(Icons.settings_ethernet),
            onPressed: _changeAddress,
          ),
        ],
      ),
    );
  }
}
