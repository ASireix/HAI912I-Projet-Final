/// Délai avant la prochaine lecture, allongé quand les échecs se suivent.
///
/// | Échecs consécutifs | Délai avant la lecture suivante |
/// |---|---|
/// | 0 (dernière lecture réussie) | [normal] |
/// | 1 | [normal] |
/// | 2 | 2 × [normal] |
/// | 3 | 4 × [normal] |
/// | n | [normal] × 2^(n-1), au plus [max] |
///
/// Avec 5 s et un plafond de 30 s : 5, 10, 20, 30, 30… Une carte éteinte ne
/// reçoit donc plus qu'une requête toutes les 30 s, et la reprise est
/// détectée au plus 30 s après son retour. Un succès revient au rythme
/// normal. Une demande manuelle lit tout de suite sans attendre le délai.
class RetryBackoff {
  RetryBackoff({
    this.normal = const Duration(seconds: 5),
    this.max = const Duration(seconds: 30),
  }) : assert(normal > Duration.zero),
       assert(max >= normal);

  final Duration normal;
  final Duration max;

  int _failures = 0;

  /// Nombre d'échecs consécutifs depuis la dernière lecture réussie.
  int get failures => _failures;

  /// Délai à attendre avant la prochaine lecture automatique.
  Duration get nextDelay {
    if (_failures <= 1) return normal;
    // Plafonné avant le calcul pour éviter tout débordement.
    final factor = 1 << (_failures - 1).clamp(0, 30);
    final delay = normal * factor;
    return delay > max ? max : delay;
  }

  void recordFailure() => _failures++;

  void recordSuccess() => _failures = 0;
}
