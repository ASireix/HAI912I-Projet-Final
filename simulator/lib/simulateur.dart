import 'dart:convert';
import 'dart:io';

/// Simulateur de l'API REST de la TTGO.
///
/// Reproduit le comportement de `api_handlers.h` pour les routes servies :
/// en-têtes CORS, type `application/json`, réponse 204 aux pré-requêtes
/// `OPTIONS` et `{"error": "Route not found"}` en 404 sur une route inconnue.
///
/// Routes servies : `GET /api/sensors`, alimentée par [sensorsJson].
class Simulateur {
  Simulateur({required this.sensorsJson});

  /// Corps JSON renvoyé par `GET /api/sensors` (format du firmware).
  final String sensorsJson;

  HttpServer? _server;

  /// Démarre le serveur. `port: 0` laisse le système choisir un port libre.
  Future<HttpServer> start({
    Object address = '0.0.0.0',
    int port = 8080,
  }) async {
    final server = await HttpServer.bind(address, port);
    _server = server;
    server.listen(_handle);
    return server;
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    _addCors(response);

    final method = request.method;
    final path = request.uri.path;
    int status;

    if (method == 'OPTIONS') {
      status = HttpStatus.noContent;
      response.statusCode = status;
    } else if (method == 'GET' && path == '/api/sensors') {
      status = HttpStatus.ok;
      _sendJson(response, status, sensorsJson);
    } else {
      status = HttpStatus.notFound;
      _sendJson(response, status, jsonEncode({'error': 'Route not found'}));
    }

    await response.close();
    stdout.writeln('[SIM] $method ${request.uri} -> $status');
  }

  static void _addCors(HttpResponse response) {
    response.headers
      ..set('Access-Control-Allow-Origin', '*')
      ..set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
      ..set('Access-Control-Allow-Headers', 'Content-Type');
  }

  static void _sendJson(HttpResponse response, int status, String body) {
    response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(body);
  }
}

/// Lit et vérifie l'exemple JSON : il doit contenir une liste `sensors`.
String chargerExemple(String chemin) {
  final contenu = File(chemin).readAsStringSync();
  final decode = jsonDecode(contenu);
  if (decode is! Map || decode['sensors'] is! List) {
    throw FormatException('$chemin : liste « sensors » attendue.');
  }
  return contenu;
}
