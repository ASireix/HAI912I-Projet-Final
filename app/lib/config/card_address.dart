/// Vérification de l'adresse de la carte saisie par l'utilisateur.
///
/// Une adresse valide est réduite à `schéma://hôte[:port]`, sans chemin :
/// les routes `/api/...` sont ajoutées par le client HTTP. Sans schéma,
/// `http://` est ajouté, car la carte ne sert que du HTTP.
sealed class CardAddressResult {
  const CardAddressResult();
}

final class ValidCardAddress extends CardAddressResult {
  const ValidCardAddress(this.uri);

  /// Adresse normalisée, par exemple `http://192.168.1.20:8080`.
  final Uri uri;
}

final class InvalidCardAddress extends CardAddressResult {
  const InvalidCardAddress(this.message);

  /// Explication affichée sous le champ de saisie.
  final String message;
}

CardAddressResult parseCardAddress(String input) {
  final text = input.trim();
  if (text.isEmpty) {
    return const InvalidCardAddress('Saisissez l’adresse de la carte.');
  }
  if (text.contains(RegExp(r'\s'))) {
    return const InvalidCardAddress('L’adresse ne doit pas contenir d’espace.');
  }

  final hasScheme = text.contains('://');
  final Uri uri;
  try {
    uri = Uri.parse(hasScheme ? text : 'http://$text');
  } on FormatException {
    return const InvalidCardAddress(
      'Adresse illisible. Exemple : http://192.168.1.20',
    );
  }

  if (uri.scheme != 'http' && uri.scheme != 'https') {
    return const InvalidCardAddress(
      'L’adresse doit commencer par http:// ou https://.',
    );
  }
  if (uri.host.isEmpty) {
    return const InvalidCardAddress(
      'Indiquez l’adresse IP ou le nom de la carte.',
    );
  }
  if (uri.userInfo.isNotEmpty ||
      (uri.path.isNotEmpty && uri.path != '/') ||
      uri.hasQuery ||
      uri.hasFragment) {
    return const InvalidCardAddress(
      'Indiquez seulement l’adresse de la carte, sans chemin. '
      'Exemple : http://192.168.1.20',
    );
  }
  if (!_validHost(uri.host)) {
    return const InvalidCardAddress(
      'Adresse IP ou nom de machine invalide. Exemple : 192.168.1.20',
    );
  }
  if (uri.hasPort && (uri.port < 1 || uri.port > 65535)) {
    return const InvalidCardAddress(
      'Le port doit être compris entre 1 et 65535.',
    );
  }

  return ValidCardAddress(
    Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
    ),
  );
}

bool _validHost(String host) {
  // Adresse IPv6 entre crochets : déjà vérifiée par Uri.parse.
  if (host.contains(':')) return true;

  // Uniquement des chiffres et des points : doit être une IPv4 complète.
  if (RegExp(r'^[0-9.]+$').hasMatch(host)) {
    final parts = host.split('.');
    return parts.length == 4 &&
        parts.every((p) {
          final n = int.tryParse(p);
          return n != null && n <= 255 && p.length <= 3;
        });
  }

  // Nom de machine : lettres, chiffres et tirets, séparés par des points.
  final label = RegExp(r'^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$');
  return host.split('.').every(label.hasMatch);
}
