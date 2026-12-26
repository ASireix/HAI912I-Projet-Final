import 'package:material_ui/material_ui.dart';

import 'sensor_reading.dart';
import 'sensor_repository.dart';

class SensorListPage extends StatefulWidget {
  const SensorListPage({super.key, required this.repository});

  final SensorRepository repository;

  @override
  State<SensorListPage> createState() => _SensorListPageState();
}

class _SensorListPageState extends State<SensorListPage> {
  late final Future<List<SensorReading>> _sensors;

  @override
  void initState() {
    super.initState();
    _sensors = widget.repository.fetchSensors();
  }

  String _formatValue(SensorReading sensor) {
    final value = sensor.value;
    if (value == null) return 'Mesure indisponible';
    return '$value ${sensor.unit}'.trim();
  }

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
            return const Center(child: Text('Impossible de lire les capteurs'));
          }
          final sensors = snapshot.requireData;
          return ListView.builder(
            itemCount: sensors.length,
            itemBuilder: (context, index) {
              final sensor = sensors[index];
              return ListTile(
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
