import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_exception.dart';

/// Accès HTTP commun à toutes les routes de la TTGO.
///
/// Applique la politique de délai et convertit chaque échec en
/// [ApiException] : [TransportException], [ApiTimeoutException],
/// [HttpStatusException] ou [MalformedJsonException]. Le décodage des
/// objets (champs et types) reste à la charge de chaque dépôt.
///
/// ## Politique de délai
///
/// Chaque requête est limitée à [defaultTimeout], soit **3 s**, de l'envoi
/// jusqu'à la réception complète du corps :
///
/// - la carte est sur le réseau local et répond en temps normal en moins
///   d'une seconde ;
/// - le firmware traite une requête à la fois dans `loop()`, et une
///   acquisition capteurs (toutes les 2 s) peut retarder la réponse : 3 s
///   couvrent ce cas sans signaler de faux échec ;
/// - le délai reste sous la période de rafraîchissement de la liste (5 s) :
///   une lecture bloquée se termine avant l'échéance suivante.
///
/// Aucune nouvelle tentative n'est faite ici. Après un délai dépassé sur un
/// `POST`, la commande a pu être exécutée : l'appelant relit l'état au lieu
/// de la renvoyer (un `toggle` rejoué annulerait le premier). L'espacement
/// des tentatives relève de D04.
class ApiClient {
  ApiClient({
    required this.client,
    required this.baseUri,
    this.timeout = defaultTimeout,
  });

  static const defaultTimeout = Duration(seconds: 3);

  final http.Client client;

  /// Adresse de la carte, par exemple `http://192.168.1.20`.
  final Uri baseUri;
  final Duration timeout;

  /// `GET <path>` et renvoie le JSON décodé (`Map`, `List`, nombre…).
  Future<Object?> getJson(String path) =>
      _send(baseUri.resolve(path), (uri) => client.get(uri));

  /// `POST <path>` avec [body] encodé en JSON, et renvoie le JSON décodé.
  Future<Object?> postJson(String path, Object? body) => _send(
    baseUri.resolve(path),
    (uri) => client.post(
      uri,
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    ),
  );

  Future<Object?> _send(
    Uri uri,
    Future<http.Response> Function(Uri uri) request,
  ) async {
    final http.Response response;
    try {
      response = await request(uri).timeout(timeout);
    } on TimeoutException {
      throw ApiTimeoutException(uri, timeout);
    } on http.ClientException catch (error) {
      // Sur mobile et desktop, `IOClient` convertit aussi les erreurs de
      // socket en `ClientException` : le cas est le même sur toutes les cibles.
      throw TransportException(uri, error);
    }

    if (response.statusCode != 200) {
      throw HttpStatusException(
        uri,
        response.statusCode,
        serverMessage: _errorMessage(response),
      );
    }

    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException catch (error) {
      throw MalformedJsonException(error);
    }
  }

  /// Champ `error` du corps d'erreur du firmware, s'il est lisible.
  static String? _errorMessage(http.Response response) {
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body case {'error': final String message}) return message;
    } on FormatException {
      // Corps d'erreur illisible : le statut suffit.
    }
    return null;
  }
}
