import 'package:material_ui/material_ui.dart';

import '../sensors/sensor_history.dart';
import '../sensors/sensor_reading.dart';

/// Découpe une série aux points vides : un segment par période continue.
List<List<HistoryPoint>> splitAtGaps(List<HistoryPoint> points) {
  final segments = <List<HistoryPoint>>[];
  var current = <HistoryPoint>[];
  for (final point in points) {
    if (point.value != null) {
      current.add(point);
    } else if (current.isNotEmpty) {
      segments.add(current);
      current = [];
    }
  }
  if (current.isNotEmpty) {
    segments.add(current);
  }
  return segments;
}

String _formatDate(DateTime time) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(time.day)}/${two(time.month)} '
      '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
}

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key, required this.history, required this.sensors});

  final SensorHistory history;
  final List<SensorReading> sensors;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Historique')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Session en cours uniquement'),
          for (final sensor in sensors)
            _SensorChart(sensor: sensor, points: history.pointsFor(sensor.id)),
        ],
      ),
    );
  }
}

class _SensorChart extends StatelessWidget {
  const _SensorChart({required this.sensor, required this.points});

  final SensorReading sensor;
  final List<HistoryPoint> points;

  @override
  Widget build(BuildContext context) {
    final title = sensor.unit.isEmpty
        ? sensor.name
        : '${sensor.name} (${sensor.unit})';
    final values = [for (final p in points) ?p.value];

    if (values.isEmpty) {
      return ListTile(
        title: Text(title),
        subtitle: const Text('Aucune donnée'),
      );
    }

    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title),
          SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [Text('$max'), Text('$min')],
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: CustomPaint(
                    painter: _ChartPainter(
                      points: points,
                      min: min,
                      max: max,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_formatDate(points.first.time)),
              Text(_formatDate(points.last.time)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter({
    required this.points,
    required this.min,
    required this.max,
    required this.color,
  });

  final List<HistoryPoint> points;
  final double min;
  final double max;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset.zero, Offset(0, size.height), line);
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      line,
    );

    final start = points.first.time;
    final duration = points.last.time.difference(start).inMilliseconds;

    Offset position(HistoryPoint p) {
      final x = duration == 0
          ? 0.0
          : p.time.difference(start).inMilliseconds / duration;
      final y = max == min ? 0.5 : (p.value! - min) / (max - min);
      return Offset(x * size.width, (1 - y) * size.height);
    }

    for (final segment in splitAtGaps(points)) {
      final path = Path();
      for (var i = 0; i < segment.length; i++) {
        final offset = position(segment[i]);
        if (i == 0) {
          path.moveTo(offset.dx, offset.dy);
        } else {
          path.lineTo(offset.dx, offset.dy);
        }
        canvas.drawCircle(offset, 3, line);
      }
      canvas.drawPath(path, line);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) => true;
}
