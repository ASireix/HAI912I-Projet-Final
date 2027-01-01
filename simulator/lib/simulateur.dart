import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Incident appliqué aux routes `/api/...` du simulateur.
enum Incident {
  /// Réponses normales.
  aucun,

  /// Réponse normale, envoyée après [Simulateur.delai].
  delai,

  /// `500 {"error":"Simulated failure"}`.
  erreur,

  /// `200` avec un corps JSON tronqué.
  jsonInvalide,

  /// Connexion fermée sans réponse, comme une carte qui disparaît du réseau.
  indisponible;

  /// Nom utilisé en ligne de commande et dans `/sim/incident`.
  String get nom => switch (this) {
        aucun => 'aucun',
        delai => 'delai',
        erreur => 'erreur',
        jsonInvalide => 'json_invalide',
        indisponible => 'indisponible',
      };

  static Incident? parNom(String nom) {
    for (final incident in values) {
      if (incident.nom == nom) return incident;
    }
    return null;
  }
}

/// Simulateur de l'API REST de la TTGO.
///
/// Reproduit le comportement de `api_handlers.h` pour les routes servies :
/// en-têtes CORS, type `application/json`, réponse 204 aux pré-requêtes
/// `OPTIONS` et `{"error": "Route not found"}` en 404 sur une route inconnue.
///
/// Routes servies : `GET /api/sensors` et `GET /api/sensor?id=<n>`,
/// alimentées par [sensorsJson]. Les routes `/sim/...` pilotent les
/// incidents (voir `README.md`).
class Simulateur {
  Simulateur({
    required this.sensorsJson,
    this.incident = Incident.aucun,
    this.delai = const Duration(seconds: 5),
  }) : _sensors = _indexer(sensorsJson);

  /// Corps JSON renvoyé par `GET /api/sensors` (format du firmware).
  final String sensorsJson;

  /// Incident en cours, modifiable pendant l'exécution.
  Incident incident;

  /// Attente appliquée par [Incident.delai].
  Duration delai;

  final Map<int, Object?> _sensors;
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
    final method = request.method;
    final path = request.uri.path;
    final String resultat;

    if (method != 'OPTIONS' && path.startsWith('/api/')) {
      resultat = await _handleApi(request);
    } else {
      resultat = '${await _handleSansIncident(request)}';
    }
    stdout.writeln('[SIM] $method ${request.uri} -> $resultat');
  }

  /// Routes `/api/...`, soumises à l'incident en cours.
  Future<String> _handleApi(HttpRequest request) async {
    switch (incident) {
      case Incident.aucun:
        break;
      case Incident.delai:
        await Future<void>.delayed(delai);
      case Incident.erreur:
        return '${await _json(request.response, 500, {
              'error': 'Simulated failure'
            })} (incident)';
      case Incident.jsonInvalide:
        _addCors(request.response);
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write('{"sensors": [');
        await request.response.close();
        return '200 tronqué (incident)';
      case Incident.indisponible:
        final socket = await request.response.detachSocket(writeHeaders: false);
        socket.destroy();
        return 'connexion fermée (incident)';
    }
    return '${await _handleSansIncident(request)}';
  }

  Future<int> _handleSansIncident(HttpRequest request) async {
    final response = request.response;
    final method = request.method;
    final path = request.uri.path;

    if (method == 'OPTIONS') {
      _addCors(response);
      response.statusCode = HttpStatus.noContent;
      await response.close();
      return HttpStatus.noContent;
    }
    if (method == 'GET' && path == '/api/sensors') {
      return _raw(response, HttpStatus.ok, sensorsJson);
    }
    if (method == 'GET' && path == '/api/sensor') {
      return _sensor(request);
    }
    if (path == '/sim/incident' && method == 'GET') {
      return _json(response, HttpStatus.ok, _etatIncident());
    }
    if (path == '/sim/incident' && method == 'POST') {
      return _changerIncident(request);
    }
    return _json(response, HttpStatus.notFound, {'error': 'Route not found'});
  }

  /// `GET /api/sensor?id=<n>`, comme `handleSensor` du firmware :
  /// `id` absent → 400, `id` non numérique → converti en 0 → 404.
  Future<int> _sensor(HttpRequest request) {
    final id = request.uri.queryParameters['id'];
    if (id == null) {
      return _json(request.response, HttpStatus.badRequest, {
        'error': 'Missing parameter: id',
      });
    }
    final sensor = _sensors[_toInt(id)];
    if (sensor == null) {
      return _json(request.response, HttpStatus.notFound, {
        'error': 'Sensor not found',
      });
    }
    return _json(request.response, HttpStatus.ok, sensor);
  }

  /// `POST /sim/incident {"incident":"delai","delai_ms":5000}`.
  Future<int> _changerIncident(HttpRequest request) async {
    final Object? body;
    try {
      body = jsonDecode(await utf8.decodeStream(request));
    } on FormatException {
      return _json(request.response, HttpStatus.badRequest, {
        'error': 'Malformed JSON',
      });
    }
    final nom = body is Map ? body['incident'] : null;
    final choisi = nom is String ? Incident.parNom(nom) : null;
    final delaiMs = body is Map ? body['delai_ms'] : null;
    if (choisi == null ||
        (delaiMs != null && (delaiMs is! int || delaiMs < 0))) {
      return _json(request.response, HttpStatus.badRequest, {
        'error':
            'incident must be one of ${Incident.values.map((i) => i.nom).join(', ')}'
                '; delai_ms must be a positive integer',
      });
    }
    incident = choisi;
    if (delaiMs is int) delai = Duration(milliseconds: delaiMs);
    stdout.writeln(
      '[SIM] incident = ${incident.nom}, délai = ${delai.inMilliseconds} ms',
    );
    return _json(request.response, HttpStatus.ok, _etatIncident());
  }

  Map<String, Object> _etatIncident() => {
        'incident': incident.nom,
        'delai_ms': delai.inMilliseconds,
      };

  /// Équivalent de `String.toInt()` d'Arduino : chiffres de tête, sinon 0.
  static int _toInt(String texte) =>
      int.tryParse(RegExp(r'^\s*[-+]?\d+').stringMatch(texte)?.trim() ?? '') ??
      0;

  static Map<int, Object?> _indexer(String sensorsJson) {
    final sensors = (jsonDecode(sensorsJson) as Map)['sensors'] as List;
    return {
      for (final sensor in sensors)
        if (sensor is Map && sensor['id'] is int) sensor['id'] as int: sensor,
    };
  }

  static void _addCors(HttpResponse response) {
    response.headers
      ..set('Access-Control-Allow-Origin', '*')
      ..set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
      ..set('Access-Control-Allow-Headers', 'Content-Type');
  }

  static Future<int> _json(HttpResponse response, int status, Object? body) =>
      _raw(response, status, jsonEncode(body));

  static Future<int> _raw(
    HttpResponse response,
    int status,
    String body,
  ) async {
    _addCors(response);
    response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(body);
    await response.close();
    return status;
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
