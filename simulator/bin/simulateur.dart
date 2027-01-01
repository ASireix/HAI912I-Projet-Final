import 'dart:io';

import 'package:simulateur_ttgo/simulateur.dart';

const _usage = '''
Usage : dart run bin/simulateur.dart [--port 8080] [--sensors <fichier.json>]
                                     [--incident <nom>] [--delai-ms 5000]

  --port      Port d'écoute (défaut : 8080).
  --sensors   Réponse de GET /api/sensors
              (défaut : ../api/exemples/sensors_synthetique.json).
  --incident  Incident au démarrage : aucun, delai, erreur, json_invalide,
              indisponible (défaut : aucun). Modifiable ensuite par
              POST /sim/incident.
  --delai-ms  Attente de l'incident « delai » (défaut : 5000).
''';

Future<void> main(List<String> args) async {
  var port = 8080;
  var sensorsPath = '../api/exemples/sensors_synthetique.json';
  Incident? incident = Incident.aucun;
  var delaiMs = 5000;

  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--port' when i + 1 < args.length:
        port = int.tryParse(args[++i]) ?? -1;
      case '--sensors' when i + 1 < args.length:
        sensorsPath = args[++i];
      case '--incident' when i + 1 < args.length:
        incident = Incident.parNom(args[++i]);
      case '--delai-ms' when i + 1 < args.length:
        delaiMs = int.tryParse(args[++i]) ?? -1;
      case '-h' || '--help':
        stdout.write(_usage);
        return;
      default:
        stderr.write('Argument inconnu : ${args[i]}\n$_usage');
        exitCode = 64;
        return;
    }
  }
  if (port < 0 || port > 65535) {
    stderr.writeln('Port invalide.');
    exitCode = 64;
    return;
  }
  if (incident == null || delaiMs < 0) {
    stderr.write('Incident ou délai invalide.\n$_usage');
    exitCode = 64;
    return;
  }

  final simulateur = Simulateur(
    sensorsJson: chargerExemple(sensorsPath),
    incident: incident,
    delai: Duration(milliseconds: delaiMs),
  );
  final server = await simulateur.start(port: port);
  stdout.writeln('[SIM] Simulateur TTGO sur http://localhost:${server.port}');
  stdout
      .writeln('[SIM] GET /api/sensors <- $sensorsPath (données synthétiques)');
  stdout.writeln(
    '[SIM] Incident : ${incident.nom} (délai $delaiMs ms), '
    'à changer par POST /sim/incident',
  );
  stdout.writeln('[SIM] Ctrl+C pour arrêter.');
}
