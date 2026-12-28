import 'dart:async';

import 'package:app/sensors/sensor_list_page.dart';
import 'package:app/sensors/sensor_reading.dart';
import 'package:app/sensors/sensor_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class ControlledRepository implements SensorRepository {
  final requests = <Completer<List<SensorReading>>>[];

  @override
  Future<List<SensorReading>> fetchSensors() {
    final request = Completer<List<SensorReading>>();
    requests.add(request);
    return request.future;
  }
}

SensorReading temperature(double value) => SensorReading(
  id: 1,
  name: 'temp_1',
  type: 'temperature',
  unit: 'C',
  value: value,
  uptimeMs: 0,
);

void main() {
  testWidgets('garde les valeurs pendant l’attente, l’échec et la reprise', (
    tester,
  ) async {
    final repository = ControlledRepository();
    var clock = DateTime(2026, 1, 1, 12);
    await tester.pumpWidget(
      MaterialApp(
        home: SensorListPage(repository: repository, now: () => clock),
      ),
    );
    repository.requests[0].complete([temperature(20)]);
    await tester.pump();
    expect(find.text('Mis à jour à 12:00:00'), findsOneWidget);

    await tester.tap(find.byTooltip('Rafraîchir'));
    await tester.pump();
    expect(find.text('20.0 C'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    repository.requests[1].completeError(Exception('hors ligne'));
    await tester.pump();
    expect(find.text('20.0 C'), findsOneWidget);
    expect(
      find.text('Données anciennes, dernière mise à jour à 12:00:00'),
      findsOneWidget,
    );

    clock = DateTime(2026, 1, 1, 12, 0, 5);
    await tester.pump(const Duration(seconds: 5));
    repository.requests[2].complete([temperature(21)]);
    await tester.pump();
    expect(find.text('21.0 C'), findsOneWidget);
    expect(find.text('Mis à jour à 12:00:05'), findsOneWidget);
  });
}
