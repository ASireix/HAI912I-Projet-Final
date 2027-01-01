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
dart run bin/simulateur.dart --incident delai --delai-ms 5000
```

Depuis l'émulateur Android, l'adresse du poste est `http://10.0.2.2:8080`.

## Routes servies

| Méthode | Route | Réponse |
|---|---|---|
| GET | `/api/sensors` | 200, contenu du fichier `--sensors` |
| GET | `/api/sensor?id=<n>` | 200 avec le capteur, 400 `Missing parameter: id`, 404 `Sensor not found` (un `id` non numérique vaut 0, comme sur la carte) |
| OPTIONS | toute route | 204 (pré-requête CORS) |
| autre | route inconnue | 404, `{"error":"Route not found"}` |
| GET | `/sim/incident` | incident en cours, par exemple `{"incident":"aucun","delai_ms":5000}` |
| POST | `/sim/incident` | change l'incident : `{"incident":"delai","delai_ms":5000}` (400 si le nom ou le délai est invalide) |

Les routes `/sim/...` n'existent pas sur la carte. Elles servent seulement à piloter le simulateur.

## Incidents

Un incident s'applique à toutes les routes `/api/...`, sauf aux pré-requêtes `OPTIONS`. Il se choisit au lancement (`--incident`) ou pendant l'exécution (`POST /sim/incident`), sans redémarrer.

| Incident | Effet | Erreur attendue côté Flutter |
|---|---|---|
| `aucun` | réponses normales | – |
| `delai` | réponse normale après `delai_ms` (5000 par défaut) | `ApiTimeoutException` si le délai dépasse 3 s |
| `erreur` | `500 {"error":"Simulated failure"}` | `HttpStatusException` |
| `json_invalide` | `200` avec le corps tronqué `{"sensors": [` | `MalformedJsonException` |
| `indisponible` | connexion fermée sans réponse, comme une carte qui disparaît du réseau | `TransportException` |

## Scénario reproductible

Dans un premier terminal :

```bash
cd simulator
dart run bin/simulateur.dart
```

Dans un second terminal :

```bash
# 1. Détail valide, puis erreurs du firmware
curl -i "http://localhost:8080/api/sensor?id=1"      # 200, capteur temp_1
curl -i "http://localhost:8080/api/sensor"           # 400 Missing parameter: id
curl -i "http://localhost:8080/api/sensor?id=99"     # 404 Sensor not found

# 2. Délai volontaire de 5 s
curl -X POST http://localhost:8080/sim/incident -d '{"incident":"delai","delai_ms":5000}'
curl -i -w "
durée : %{time_total} s
" http://localhost:8080/api/sensors

# 3. Erreur serveur, puis carte indisponible
curl -X POST http://localhost:8080/sim/incident -d '{"incident":"erreur"}'
curl -i http://localhost:8080/api/sensors           # 500
curl -X POST http://localhost:8080/sim/incident -d '{"incident":"indisponible"}'
curl -i http://localhost:8080/api/sensors           # curl: (52) Empty reply from server

# 4. Retour de la carte (S8)
curl -X POST http://localhost:8080/sim/incident -d '{"incident":"aucun"}'
curl -i http://localhost:8080/api/sensors           # 200
```

Comme le firmware, chaque réponse porte les en-têtes `Access-Control-Allow-Origin: *`, `Access-Control-Allow-Methods: GET, POST, OPTIONS` et `Access-Control-Allow-Headers: Content-Type`, ce qui permet d'appeler le simulateur depuis Flutter Web.

## Vérifier

```bash
curl -i http://localhost:8080/api/sensors
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
```
