import 'dart:io';

import 'package:simulateur_ttgo/simulateur.dart';

const _usage = '''
Usage : dart run bin/simulateur.dart [--port 8080] [--sensors <fichier.json>]

  --port     Port d'écoute (défaut : 8080).
  --sensors  Réponse de GET /api/sensors
             (défaut : ../api/exemples/sensors_synthetique.json).
''';

Future<void> main(List<String> args) async {
  var port = 8080;
  var sensorsPath = '../api/exemples/sensors_synthetique.json';

  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--port' when i + 1 < args.length:
        port = int.tryParse(args[++i]) ?? -1;
      case '--sensors' when i + 1 < args.length:
        sensorsPath = args[++i];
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

  final simulateur = Simulateur(sensorsJson: chargerExemple(sensorsPath));
  final server = await simulateur.start(port: port);
  stdout.writeln('[SIM] Simulateur TTGO sur http://localhost:${server.port}');
  stdout
      .writeln('[SIM] GET /api/sensors <- $sensorsPath (données synthétiques)');
  stdout.writeln('[SIM] Ctrl+C pour arrêter.');
}
