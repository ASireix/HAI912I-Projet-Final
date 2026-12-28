import 'package:material_ui/material_ui.dart';

import 'sensor_reading.dart';

class SensorDetailPage extends StatelessWidget {
  const SensorDetailPage({super.key, required this.sensor});

  final SensorReading sensor;

  @override
  Widget build(BuildContext context) {
    final value = sensor.value;
    final rows = [
      ('Identifiant', '${sensor.id}'),
      ('Type', sensor.type),
      ('Valeur', value == null ? 'Mesure indisponible' : '$value'),
      ('Unité', sensor.unit.isEmpty ? 'Aucune' : sensor.unit),
      (
        'Date',
        'Mesurée ${sensor.uptimeMs ~/ 1000} s après le démarrage de la carte',
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(sensor.name)),
      body: ListView(
        children: [
          for (final (label, text) in rows)
            ListTile(title: Text(label), subtitle: Text(text)),
        ],
      ),
    );
  }
}
