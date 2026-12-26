class SensorReading {
  const SensorReading({
    required this.id,
    required this.name,
    required this.type,
    required this.unit,
    required this.value,
    required this.uptimeMs,
  });

  final int id;
  final String name;
  final String type;
  final String unit;

  /// Une mesure indisponible vaut null. Zéro est une mesure valide.
  final double? value;

  /// Millisecondes écoulées depuis le démarrage de l’ESP32.
  /// Correspond au champ JSON `timestamp`.
  final int uptimeMs;
}
