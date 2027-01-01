import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'etat_carte.dart';

export 'etat_carte.dart';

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
/// Reproduit le comportement de `api_handlers.h` : en-têtes CORS, type
/// `application/json`, réponse 204 aux pré-requêtes `OPTIONS` et
/// `{"error": "Route not found"}` en 404 sur une route inconnue.
///
/// Toutes les routes du firmware sont servies. Capteurs, LED, mode et seuil
/// vivent dans un [EtatCarte] qui garde l'état entre les requêtes. Les
/// routes `/sim/...` pilotent les incidents et simulent les événements
/// extérieurs à l'application (voir `README.md`).
class Simulateur {
  Simulateur({
    required this.sensorsJson,
    this.incident = Incident.aucun,
    this.delai = const Duration(seconds: 5),
  })  : etat = EtatCarte(_capteurs(sensorsJson)),
        _uptimeDepart = _dernierTimestamp(sensorsJson);

  /// Corps JSON initial de `GET /api/sensors` (format du firmware).
  final String sensorsJson;

  /// État de la carte simulée, conservé entre les requêtes.
  final EtatCarte etat;

  /// Incident en cours, modifiable pendant l'exécution.
  Incident incident;

  /// Attente appliquée par [Incident.delai].
  Duration delai;

  final int _uptimeDepart;
  final _chrono = Stopwatch()..start();
  HttpServer? _server;

  /// Temps écoulé depuis le « démarrage » de la carte simulée, en ms.
  /// Part du plus grand `timestamp` de l'exemple pour rester cohérent.
  int get uptimeMs => _uptimeDepart + _chrono.elapsedMilliseconds;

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
    final route = '${request.method} ${request.uri.path}';

    if (request.method == 'OPTIONS') {
      _addCors(response);
      response.statusCode = HttpStatus.noContent;
      await response.close();
      return HttpStatus.noContent;
    }

    try {
      final Object reponse = switch (route) {
        'GET /api/status' => _status(),
        'GET /api/sensors' => {'sensors': etat.capteurs},
        'GET /api/sensor' => _sensor(request),
        'GET /api/led' => etat.led(),
        'POST /api/led' => etat.commanderLed(await _corps(request)),
        'POST /api/led/color' => etat.changerCouleur(await _corps(request)),
        'GET /api/threshold' => etat.seuil(),
        'POST /api/threshold' => etat.changerSeuil(await _corps(request)),
        'GET /sim/incident' => _etatIncident(),
        'POST /sim/incident' => _changerIncident(await _corps(request)),
        'POST /sim/bouton' => _bouton(await _corps(request)),
        'POST /sim/capteur' => _mesure(await _corps(request)),
        _ => throw const ErreurApi(404, 'Route not found'),
      };
      return await _json(response, HttpStatus.ok, reponse);
    } on ErreurApi catch (erreur) {
      return _json(response, erreur.statut, {'error': erreur.message});
    }
  }

  /// `GET /api/status` (`handleStatus`), avec des valeurs réseau fictives.
  Map<String, Object?> _status() => {
        'version': '1.0.0',
        'uptime_ms': uptimeMs,
        'wifi_ip': '127.0.0.1',
        'wifi_rssi': -50,
        'free_heap': 200000,
        'led': etat.led(),
        'threshold': etat.seuil(),
      };

  /// `GET /api/sensor?id=<n>`, comme `handleSensor` du firmware :
  /// `id` absent → 400, `id` non numérique → converti en 0 → 404.
  Map<String, Object?> _sensor(HttpRequest request) {
    final id = request.uri.queryParameters['id'];
    if (id == null) throw const ErreurApi(400, 'Missing parameter: id');
    final sensor = etat.capteur(_toInt(id));
    if (sensor == null) throw const ErreurApi(404, 'Sensor not found');
    return sensor;
  }

  /// Corps JSON d'un `POST`, lu comme `parseBody` du firmware.
  static Future<Object?> _corps(HttpRequest request) async {
    final texte = await utf8.decodeStream(request);
    if (texte.isEmpty) throw const ErreurApi(400, 'Missing JSON body');
    try {
      return jsonDecode(texte);
    } on FormatException {
      throw const ErreurApi(400, 'Malformed JSON');
    }
  }

  /// `POST /sim/bouton {"bouton":"gauche"|"droit"}` : appui sur un bouton
  /// de la carte. Renvoie l'état de la LED après l'appui.
  Map<String, Object?> _bouton(Object? corps) {
    switch (corps is Map ? corps['bouton'] : null) {
      case 'gauche':
        etat.boutonGauche();
      case 'droit':
        etat.boutonDroit();
      default:
        throw const ErreurApi(400, 'bouton must be gauche or droit');
    }
    stdout.writeln('[SIM] bouton → LED ${etat.led()}');
    return etat.led();
  }

  /// `POST /sim/capteur {"id":1,"value":30}` : nouvelle mesure, puis
  /// réévaluation du mode auto. `value` peut valoir null (lecture invalide).
  Map<String, Object?> _mesure(Object? corps) {
    final id = corps is Map ? corps['id'] : null;
    final valeur = corps is Map ? corps['value'] : null;
    if (id is! int ||
        !(corps as Map).containsKey('value') ||
        (valeur != null && valeur is! num)) {
      throw const ErreurApi(
          400, 'id (integer) and value (number or null) required');
    }
    etat.changerMesure(id, (valeur as num?)?.toDouble(), uptimeMs: uptimeMs);
    stdout.writeln('[SIM] capteur $id = $valeur → LED ${etat.led()}');
    return etat.capteur(id)!;
  }

  /// `POST /sim/incident {"incident":"delai","delai_ms":5000}`.
  Map<String, Object> _changerIncident(Object? corps) {
    final nom = corps is Map ? corps['incident'] : null;
    final choisi = nom is String ? Incident.parNom(nom) : null;
    final delaiMs = corps is Map ? corps['delai_ms'] : null;
    if (choisi == null ||
        (delaiMs != null && (delaiMs is! int || delaiMs < 0))) {
      throw ErreurApi(
        400,
        'incident must be one of ${Incident.values.map((i) => i.nom).join(', ')}'
        '; delai_ms must be a positive integer',
      );
    }
    incident = choisi;
    if (delaiMs is int) delai = Duration(milliseconds: delaiMs);
    stdout.writeln(
      '[SIM] incident = ${incident.nom}, délai = ${delai.inMilliseconds} ms',
    );
    return _etatIncident();
  }

  Map<String, Object> _etatIncident() => {
        'incident': incident.nom,
        'delai_ms': delai.inMilliseconds,
      };

  /// Équivalent de `String.toInt()` d'Arduino : chiffres de tête, sinon 0.
  static int _toInt(String texte) =>
      int.tryParse(RegExp(r'^\s*[-+]?\d+').stringMatch(texte)?.trim() ?? '') ??
      0;

  static List<Map<String, Object?>> _capteurs(String sensorsJson) => [
        for (final c in (jsonDecode(sensorsJson) as Map)['sensors'] as List)
          if (c is Map<String, Object?>) c,
      ];

  static int _dernierTimestamp(String sensorsJson) => _capteurs(sensorsJson)
      .map((c) => c['timestamp'])
      .whereType<int>()
      .fold(0, (a, b) => a > b ? a : b);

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
