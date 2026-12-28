import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'sensor_detail_page.dart';
import 'sensor_reading.dart';
import 'sensor_repository.dart';

class SensorListPage extends StatefulWidget {
  const SensorListPage({super.key, required this.repository});

  final SensorRepository repository;

  @override
  State<SensorListPage> createState() => _SensorListPageState();
}

class _SensorListPageState extends State<SensorListPage> {
  late Future<List<SensorReading>> _sensors;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    // L'erreur est affichée par le FutureBuilder.
    _sensors = widget.repository.fetchSensors()..ignore();
  }

  String _formatValue(SensorReading sensor) {
    final value = sensor.value;
    if (value == null) return 'Mesure indisponible';
    return '$value ${sensor.unit}'.trim();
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
      appBar: AppBar(title: const Text('Capteurs')),
      body: FutureBuilder<List<SensorReading>>(
        future: _sensors,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Impossible de lire les capteurs'),
                  TextButton(
                    onPressed: () => setState(_load),
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            );
          }
          final sensors = snapshot.requireData;
          if (sensors.isEmpty) {
            return const Center(child: Text('Aucun capteur'));
          }
          return ListView.builder(
            itemCount: sensors.length,
            itemBuilder: (context, index) {
              final sensor = sensors[index];
              return ListTile(
                leading: Icon(_iconFor(sensor.type)),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SensorDetailPage(sensor: sensor),
                  ),
                ),
                title: Text(sensor.name),
                subtitle: Text(_formatValue(sensor)),
              );
            },
          );
        },
      ),
    );
  }
}
