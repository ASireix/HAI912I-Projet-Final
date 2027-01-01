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

Toutes les routes du firmware sont simulées, avec les mêmes corps, statuts et messages d'erreur (voir `api/contrat.md`). La LED, le mode et le seuil sont **conservés entre les requêtes**, et reviennent aux valeurs de démarrage de la carte quand on relance le simulateur.

| Méthode | Route | Réponse |
|---|---|---|
| GET | `/api/status` | 200, état global. `uptime_ms` avance, l'IP et le RSSI sont fictifs. |
| GET | `/api/sensors` | 200, capteurs du fichier `--sensors`, mis à jour par `/sim/capteur` |
| GET | `/api/sensor?id=<n>` | 200 avec le capteur, 400 `Missing parameter: id`, 404 `Sensor not found` (un `id` non numérique vaut 0, comme sur la carte) |
| GET | `/api/led` | 200 `{"state":"OFF","color":"GREEN","mode":"MANUAL"}` au démarrage |
| POST | `/api/led` | `{"state":"on"\|"off"\|"toggle"}` : 200 avec la LED, **passe en mode manuel**. 400 si `state` est absent ou invalide. |
| POST | `/api/led/color` | `{"color":"RED"\|"GREEN"\|"BLUE"}` : 200, ne change ni l'état ni le mode. 400 sinon. |
| GET | `/api/threshold` | 200 `{"sensor_id":1,"value":25,"direction":"above","hysteresis":0.5,"auto_mode":false}` au démarrage |
| POST | `/api/threshold` | 200 avec le seuil confirmé. Refus 400 ou 404 dans l'ordre du firmware, **sans rien modifier**. `enabled` absent active le mode auto. |
| OPTIONS | toute route | 204 (pré-requête CORS) |
| autre | route ou méthode inconnue | 404, `{"error":"Route not found"}` |

Un `POST` sans corps répond `400 Missing JSON body`, un JSON mal formé `400 Malformed JSON`.

En mode auto, la LED suit le seuil avec une hystérésis de 0,5, comme `decideLed` : en `above`, elle s'allume au-dessus de `value + 0.5` et s'éteint sous `value - 0.5`. Une mesure `null` ne change rien. Le rouge temporaire sur vibration n'est pas simulé, puisqu'il n'est pas visible dans l'API.

### Routes de pilotage

Elles n'existent pas sur la carte et ne servent qu'à piloter le simulateur. Les incidents ne s'y appliquent pas.

| Méthode | Route | Effet |
|---|---|---|
| GET | `/sim/incident` | incident en cours, par exemple `{"incident":"aucun","delai_ms":5000}` |
| POST | `/sim/incident` | change l'incident : `{"incident":"delai","delai_ms":5000}` (400 si le nom ou le délai est invalide) |
| POST | `/sim/bouton` | `{"bouton":"gauche"}` : inverse la LED et passe en manuel. `{"bouton":"droit"}` : bascule le mode auto. |
| POST | `/sim/capteur` | `{"id":1,"value":26}` : nouvelle mesure (ou `null`), datée de l'`uptime_ms` courant, puis réévaluation du mode auto. |

`/sim/bouton` et `/sim/capteur` reproduisent les changements d'état qui arrivent sans que l'application ait envoyé de commande. Ils servent à vérifier que l'application relit l'état confirmé (L06).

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

### LED et seuil

```bash
# 1. LED : lire, commander, relire
curl http://localhost:8080/api/led                                   # OFF GREEN MANUAL
curl -X POST http://localhost:8080/api/led -d '{"state":"on"}'       # ON GREEN MANUAL
curl -X POST http://localhost:8080/api/led/color -d '{"color":"RED"}'
curl http://localhost:8080/api/led                                   # ON RED MANUAL

# 2. Seuil : lire, modifier, relire
curl http://localhost:8080/api/threshold                             # value 25, auto_mode false
curl -X POST http://localhost:8080/api/threshold -d '{"sensor_id":1,"value":28,"direction":"above"}'
curl http://localhost:8080/api/threshold                             # value 28, auto_mode true

# 3. Seuil refusé : la configuration confirmée est conservée (S6)
curl -i -X POST http://localhost:8080/api/threshold -d '{"value":200}'   # 400 value out of range
curl http://localhost:8080/api/threshold                             # toujours value 28

# 4. Passage en manuel par une commande LED
curl -X POST http://localhost:8080/api/led -d '{"state":"toggle"}'   # mode MANUAL

# 5. Changements sans l'application (L06)
curl -X POST http://localhost:8080/sim/bouton -d '{"bouton":"droit"}'    # mode AUTO
curl -X POST http://localhost:8080/sim/capteur -d '{"id":1,"value":29}'  # franchit 28 + 0,5
curl http://localhost:8080/api/led                                   # ON, AUTO
```

Comme le firmware, chaque réponse porte les en-têtes `Access-Control-Allow-Origin: *`, `Access-Control-Allow-Methods: GET, POST, OPTIONS` et `Access-Control-Allow-Headers: Content-Type`, ce qui permet d'appeler le simulateur depuis Flutter Web.

## Vérifier

```bash
curl -i http://localhost:8080/api/sensors
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
```
