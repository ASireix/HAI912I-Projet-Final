/// Réponse de l'API reçue mais inutilisable.
///
/// Les sous-classes indiquent la cause pour que l'appelant puisse réagir
/// sans analyser de message. [path] désigne l'emplacement fautif dans le
/// JSON, par exemple `sensors[1].value`.
sealed class ApiDecodingException implements Exception {
  const ApiDecodingException();

  String get message;

  @override
  String toString() => '$runtimeType: $message';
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
