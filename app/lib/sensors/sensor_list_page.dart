import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'sensor_detail_page.dart';
import 'sensor_reading.dart';
import 'sensor_repository.dart';

class SensorListPage extends StatefulWidget {
  const SensorListPage({
    super.key,
    required this.repository,
    this.refreshPeriod = const Duration(seconds: 5),
    this.now = DateTime.now,
    this.actions = const [],
  });

  final SensorRepository repository;

  /// La carte mesure toutes les 2 s : 5 s limite la charge sur l'ESP32.
  final Duration refreshPeriod;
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
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(widget.refreshPeriod, (_) => _refresh());
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final sensors = await widget.repository.fetchSensors();
      if (!mounted) return;
      setState(() {
        _sensors = sensors;
        _updatedAt = widget.now();
        _failed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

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
          child: Text(
            _failed
                ? 'Données anciennes, dernière mise à jour à $time'
                : 'Mis à jour à $time',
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
