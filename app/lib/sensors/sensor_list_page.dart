import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'retry_backoff.dart';
import 'sensor_detail_page.dart';
import 'sensor_reading.dart';
import 'sensor_repository.dart';

class SensorListPage extends StatefulWidget {
  const SensorListPage({
    super.key,
    required this.repository,
    this.refreshPeriod = const Duration(seconds: 5),
    this.maxRetryDelay = const Duration(seconds: 30),
    this.now = DateTime.now,
    this.actions = const [],
  });

  final SensorRepository repository;

  /// La carte mesure toutes les 2 s : 5 s limite la charge sur l'ESP32.
  final Duration refreshPeriod;

  /// Plafond de l'attente entre deux tentatives quand les échecs se suivent
  /// (voir [RetryBackoff]).
  final Duration maxRetryDelay;
  final DateTime Function() now;

  /// Boutons ajoutés à droite de « Rafraîchir » dans la barre de titre.
  final List<Widget> actions;

  @override
  State<SensorListPage> createState() => _SensorListPageState();
}

class _SensorListPageState extends State<SensorListPage> {
  List<SensorReading>? _sensors;
  DateTime? _updatedAt;
  bool _loading = false;
  bool _failed = false;
  late final RetryBackoff _backoff = RetryBackoff(
    normal: widget.refreshPeriod,
    max: widget.maxRetryDelay,
  );
  Timer? _timer;

  /// Attente avant la prochaine tentative automatique, affichée après un
  /// échec.
  Duration? _retryIn;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Lit les capteurs, puis programme la lecture suivante.
  ///
  /// Une seule minuterie à la fois : la suivante n'est programmée qu'une
  /// fois la lecture terminée, après un délai qui s'allonge quand les échecs
  /// se suivent. Un appui sur « Rafraîchir » ou « Réessayer » lit tout de
  /// suite et remplace la lecture programmée.
  Future<void> _refresh() async {
    if (_loading) return;
    _timer?.cancel();
    setState(() => _loading = true);
    try {
      final sensors = await widget.repository.fetchSensors();
      if (!mounted) return;
      _backoff.recordSuccess();
      setState(() {
        _sensors = sensors;
        _updatedAt = widget.now();
        _failed = false;
      });
    } catch (_) {
      if (!mounted) return;
      _backoff.recordFailure();
      setState(() => _failed = true);
    } finally {
      if (mounted) {
        final delay = _backoff.nextDelay;
        _timer = Timer(delay, _refresh);
        setState(() {
          _loading = false;
          _retryIn = _failed ? delay : null;
        });
      }
    }
  }

  String _retryText(Duration delay) =>
      'Nouvelle tentative automatique dans ${delay.inSeconds} s';

  String _formatValue(SensorReading sensor) {
    final value = sensor.value;
    if (value == null) return 'Mesure indisponible';
    return '$value ${sensor.unit}'.trim();
  }

  String _formatTime(DateTime time) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
  }

  IconData _iconFor(String type) => switch (type) {
    'temperature' => Icons.thermostat,
    'light' => Icons.light_mode,
    'vibration' => Icons.vibration,
    _ => Icons.sensors,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Capteurs'),
        actions: [
          IconButton(
            tooltip: 'Rafraîchir',
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _refresh,
          ),
          ...widget.actions,
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    final sensors = _sensors;
    if (sensors == null) {
      if (_loading) {
        return const Center(child: CircularProgressIndicator());
      }
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Impossible de lire les capteurs'),
            if (_retryIn case final delay?) Text(_retryText(delay)),
            TextButton(onPressed: _refresh, child: const Text('Réessayer')),
          ],
        ),
      );
    }

    final time = _formatTime(_updatedAt!);
    return Column(
      children: [
        if (_loading) const LinearProgressIndicator(),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              Text(
                _failed
                    ? 'Données anciennes, dernière mise à jour à $time'
                    : 'Mis à jour à $time',
              ),
              if (_failed && !_loading)
                if (_retryIn case final delay?) Text(_retryText(delay)),
            ],
          ),
        ),
        Expanded(
          child: sensors.isEmpty
              ? const Center(child: Text('Aucun capteur'))
              : ListView.builder(
                  itemCount: sensors.length,
                  itemBuilder: (context, index) {
                    final sensor = sensors[index];
                    return ListTile(
                      leading: Icon(_iconFor(sensor.type)),
                      title: Text(sensor.name),
                      subtitle: Text(_formatValue(sensor)),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SensorDetailPage(sensor: sensor),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
