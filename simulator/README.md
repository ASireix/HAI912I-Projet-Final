# Simulateur TTGO

Serveur HTTP en Dart qui imite l'API REST de la TTGO (`api_handlers.h`). Il permet de développer et de tester l'application Flutter sans la carte.

Les réponses servies sont **synthétiques** (`api/exemples/sensors_synthetique.json`) et non des captures de la carte réelle.

## Lancer

Prérequis : le SDK Dart fourni avec Flutter.

```bash
cd simulator
dart pub get
dart run bin/simulateur.dart            # http://localhost:8080
dart run bin/simulateur.dart --port 9000 --sensors ../api/exemples/sensors_synthetique.json
```

Depuis l'émulateur Android, l'adresse du poste est `http://10.0.2.2:8080`.

## Routes servies

| Méthode | Route | Réponse |
|---|---|---|
| GET | `/api/sensors` | 200, contenu du fichier `--sensors` |
| OPTIONS | toute route | 204 (pré-requête CORS) |
| autre | route inconnue | 404, `{"error":"Route not found"}` |

Comme le firmware, chaque réponse porte les en-têtes `Access-Control-Allow-Origin: *`, `Access-Control-Allow-Methods: GET, POST, OPTIONS` et `Access-Control-Allow-Headers: Content-Type`, ce qui permet d'appeler le simulateur depuis Flutter Web.

## Vérifier

```bash
curl -i http://localhost:8080/api/sensors
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
```
