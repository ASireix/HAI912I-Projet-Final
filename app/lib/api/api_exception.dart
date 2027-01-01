/// Échec d'un appel à l'API de la TTGO, classé par cause.
///
/// | Catégorie | Classe | Cause |
/// |---|---|---|
/// | transport | [TransportException] | carte injoignable, connexion coupée |
/// | délai | [ApiTimeoutException] | pas de réponse dans le délai fixé |
/// | statut | [HttpStatusException] | réponse reçue avec un statut autre que 200 |
/// | contenu | [ApiDecodingException] | réponse 200 inutilisable |
///
/// La classe est scellée : un `switch` sur un [ApiException] doit traiter
/// chaque catégorie, et le compilateur signale un oubli.
sealed class ApiException implements Exception {
  const ApiException();

  String get message;

  @override
  String toString() => '$runtimeType: $message';
}

/// La requête n'a pas pu aboutir : réseau absent, carte éteinte, adresse
/// erronée ou connexion interrompue.
final class TransportException extends ApiException {
  const TransportException(this.uri, this.cause);

  final Uri uri;
  final Object cause;

  @override
  String get message => 'carte injoignable ($uri) : $cause';
}

/// La carte n'a pas répondu dans le délai fixé.
///
/// Pour une commande, la carte a pu l'exécuter malgré tout : relire l'état
/// plutôt que renvoyer la commande (voir `api/contrat.md`).
final class ApiTimeoutException extends ApiException {
  const ApiTimeoutException(this.uri, this.timeout);

  final Uri uri;
  final Duration timeout;

  @override
  String get message =>
      'pas de réponse de $uri en ${timeout.inMilliseconds} ms';
}

/// La carte a répondu avec un statut autre que 200.
///
/// [serverMessage] reprend le champ `error` du corps quand il existe. Il sert
/// au diagnostic : l'application se fie à [statusCode].
final class HttpStatusException extends ApiException {
  const HttpStatusException(this.uri, this.statusCode, {this.serverMessage});

  final Uri uri;
  final int statusCode;
  final String? serverMessage;

  /// `400` : requête refusée (corps invalide, valeur hors limites…).
  bool get isBadRequest => statusCode == 400;

  /// `404` : capteur ou route inconnus.
  bool get isNotFound => statusCode == 404;

  @override
  String get message =>
      'statut HTTP $statusCode pour $uri'
      '${serverMessage == null ? '' : ' : $serverMessage'}';
}

/// Réponse 200 reçue mais inutilisable.
///
/// Les sous-classes indiquent la cause pour que l'appelant puisse réagir
/// sans analyser de message. [path] désigne l'emplacement fautif dans le
/// JSON, par exemple `sensors[1].value`.
sealed class ApiDecodingException extends ApiException {
  const ApiDecodingException();
}

/// Le corps n'est pas du JSON valide (ou pas de l'UTF-8).
final class MalformedJsonException extends ApiDecodingException {
  const MalformedJsonException(this.cause);

  final FormatException cause;

  @override
  String get message => 'JSON mal formé : ${cause.message}';
}

/// Un champ obligatoire est absent.
final class MissingFieldException extends ApiDecodingException {
  const MissingFieldException(this.path);

  final String path;

  @override
  String get message => 'champ manquant : $path';
}

/// Un champ est présent mais n'a pas le type attendu.
final class UnexpectedTypeException extends ApiDecodingException {
  const UnexpectedTypeException(this.path, this.expected, this.actual);

  final String path;
  final String expected;
  final Object? actual;

  @override
  String get message =>
      'type inattendu pour $path : $expected attendu, '
      '${actual == null ? 'null' : actual.runtimeType} reçu';
}
