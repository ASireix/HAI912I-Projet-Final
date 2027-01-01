/// État simulé de la carte : capteurs, LED, mode et seuil.
///
/// Reproduit `led_control.h`, `buttons.h` et les handlers LED et seuil de
/// `api_handlers.h` (firmware 1.0.0). Aucune entrée/sortie ici : les routes
/// HTTP sont dans `simulateur.dart`.
library;

/// Zone morte autour du seuil (`HYSTERESIS` dans `config.h`).
const hysteresis = 0.5;

/// Erreur renvoyée telle quelle par l'API : statut et message du firmware.
class ErreurApi implements Exception {
  const ErreurApi(this.statut, this.message);

  final int statut;
  final String message;

  @override
  String toString() => '$statut $message';
}

class EtatCarte {
  EtatCarte(List<Map<String, Object?>> capteurs)
      : capteurs = [for (final c in capteurs) Map.of(c)];

  /// Capteurs au format du firmware, modifiables par [changerMesure].
  final List<Map<String, Object?>> capteurs;

  // Valeurs au démarrage de la carte (`led_control.h`).
  bool ledAllumee = false;
  String couleur = 'GREEN';
  bool modeAuto = false;
  int seuilCapteur = 1;
  double seuilValeur = 25;
  bool seuilAuDessus = true;

  Map<String, Object?>? capteur(int id) {
    for (final c in capteurs) {
      if (c['id'] == id) return c;
    }
    return null;
  }

  /// Objet Led de `fillLed`.
  Map<String, Object?> led() => {
        'state': ledAllumee ? 'ON' : 'OFF',
        'color': couleur,
        'mode': modeAuto ? 'AUTO' : 'MANUAL',
      };

  /// Objet Seuil de `fillThreshold`.
  Map<String, Object?> seuil() => {
        'sensor_id': seuilCapteur,
        'value': _nombre(seuilValeur),
        'direction': seuilAuDessus ? 'above' : 'below',
        'hysteresis': hysteresis,
        'auto_mode': modeAuto,
      };

  /// `POST /api/led` (`handlePostLed`) : passe toujours en mode manuel.
  Map<String, Object?> commanderLed(Object? corps) {
    final etat = _champ(corps, 'state');
    if (etat is! String) throw const ErreurApi(400, 'Missing field: state');
    switch (etat.toLowerCase()) {
      case 'on':
        ledAllumee = true;
      case 'off':
        ledAllumee = false;
      case 'toggle':
        ledAllumee = !ledAllumee;
      default:
        throw const ErreurApi(400, 'state must be on, off or toggle');
    }
    modeAuto = false;
    return led();
  }

  /// `POST /api/led/color` (`handlePostColor`) : ne change ni l'état ni le mode.
  Map<String, Object?> changerCouleur(Object? corps) {
    final valeur = _champ(corps, 'color');
    final nom = valeur is String ? valeur.toUpperCase() : null;
    if (nom != 'RED' && nom != 'GREEN' && nom != 'BLUE') {
      throw const ErreurApi(400, 'color must be RED, GREEN or BLUE');
    }
    couleur = nom!;
    return led();
  }

  /// `POST /api/threshold` (`handlePostThreshold`).
  ///
  /// Contrôles dans l'ordre du firmware. Au premier échec, rien n'est
  /// modifié : la configuration précédente est conservée.
  Map<String, Object?> changerSeuil(Object? corps) {
    final valeur = _champ(corps, 'value');
    if (valeur is! num) {
      throw const ErreurApi(400, 'Missing or invalid field: value');
    }
    // `body["sensor_id"] | threshold.sensorId` : un entier, sinon l'actuel.
    final id = _champ(corps, 'sensor_id');
    final capteurId = id is int ? id : seuilCapteur;
    if (capteur(capteurId) == null) {
      throw const ErreurApi(404, 'Sensor not found');
    }
    if (valeur < -50 || valeur > 150) {
      throw const ErreurApi(400, 'value out of range [-50, 150]');
    }
    final dir = _champ(corps, 'direction');
    final direction =
        dir is String ? dir.toLowerCase() : (seuilAuDessus ? 'above' : 'below');
    if (direction != 'above' && direction != 'below') {
      throw const ErreurApi(400, 'direction must be above or below');
    }
    // `body["enabled"] | true` : un booléen, sinon le mode auto s'active.
    final enabled = _champ(corps, 'enabled');

    seuilCapteur = capteurId;
    seuilValeur = valeur.toDouble();
    seuilAuDessus = direction == 'above';
    modeAuto = enabled is bool ? enabled : true;
    _appliquerAuto();
    return seuil();
  }

  /// Bouton gauche (`buttons.h`) : inverse la LED, passe en manuel.
  void boutonGauche() {
    modeAuto = false;
    ledAllumee = !ledAllumee;
  }

  /// Bouton droit (`buttons.h`) : active ou désactive le mode auto.
  void boutonDroit() {
    modeAuto = !modeAuto;
    _appliquerAuto();
  }

  /// Nouvelle mesure, comme une acquisition suivie de `updateAuto()`.
  void changerMesure(int id, double? valeur, {required int uptimeMs}) {
    final c = capteur(id);
    if (c == null) throw const ErreurApi(404, 'Sensor not found');
    c['value'] = valeur == null ? null : _nombre(valeur);
    for (final autre in capteurs) {
      autre['timestamp'] = uptimeMs;
    }
    _appliquerAuto();
  }

  /// `updateAuto()` : en mode auto, décide la LED avec hystérésis.
  void _appliquerAuto() {
    if (!modeAuto) return;
    final valeur = capteur(seuilCapteur)?['value'];
    if (valeur is! num) return; // mesure invalide : on ne change rien
    ledAllumee = deciderLed(
      ledAllumee,
      valeur.toDouble(),
      seuilValeur,
      auDessus: seuilAuDessus,
    );
  }

  static Object? _champ(Object? corps, String cle) =>
      corps is Map ? corps[cle] : null;

  /// Arrondi à 2 décimales comme `setFloat`, et entier si possible pour
  /// obtenir `25` plutôt que `25.0` en JSON.
  static num _nombre(double v) {
    final arrondi = (v * 100).roundToDouble() / 100;
    return arrondi == arrondi.truncateToDouble() ? arrondi.toInt() : arrondi;
  }
}

/// `decideLed` de `led_control.h`.
bool deciderLed(
  bool actuelle,
  double valeur,
  double seuil, {
  required bool auDessus,
}) {
  final haut = valeur > seuil + hysteresis;
  final bas = valeur < seuil - hysteresis;
  if (auDessus) {
    if (haut) return true;
    if (bas) return false;
  } else {
    if (bas) return true;
    if (haut) return false;
  }
  return actuelle;
}
