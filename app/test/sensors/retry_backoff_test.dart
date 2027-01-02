import 'package:app/sensors/retry_backoff.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('délais 5, 5, 10, 20, 30, 30 s puis retour à 5 s après un succès', () {
    final backoff = RetryBackoff();
    final delais = <int>[backoff.nextDelay.inSeconds];
    for (var i = 0; i < 6; i++) {
      backoff.recordFailure();
      delais.add(backoff.nextDelay.inSeconds);
    }
    expect(delais, [5, 5, 10, 20, 30, 30, 30]);

    backoff.recordSuccess();
    expect(backoff.failures, 0);
    expect(backoff.nextDelay, const Duration(seconds: 5));
  });

  test('le plafond tient même après de très nombreux échecs', () {
    final backoff = RetryBackoff(
      normal: const Duration(seconds: 2),
      max: const Duration(minutes: 1),
    );
    for (var i = 0; i < 1000; i++) {
      backoff.recordFailure();
    }
    expect(backoff.nextDelay, const Duration(minutes: 1));
  });

  test('un plafond égal au rythme normal désactive l’allongement', () {
    final backoff = RetryBackoff(max: const Duration(seconds: 5));
    backoff
      ..recordFailure()
      ..recordFailure()
      ..recordFailure();
    expect(backoff.nextDelay, const Duration(seconds: 5));
  });
}
