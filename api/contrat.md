# Contrat de l'API REST de la TTGO

Référence : firmware `1.0.0` (`FW_VERSION`, `config.h`). Chaque route renvoie vers son handler dans `api_handlers.h`.

**État :** brouillon établi à partir du code du firmware. Les réponses réelles seront capturées dans A02 (#16). La section [Écarts](#écarts-relevés) sera alors complétée.

## Règles communes

| Sujet | Comportement | Source |
|---|---|---|
| Adresse | `http://<IP de la carte>`, port 80, HTTP sans TLS ni authentification. L'IP est affichée sur le moniteur série. | `apiInit`, `wifi_manager.h` |
| Format | Toutes les réponses, erreurs comprises, ont un corps JSON avec `Content-Type: application/json`. | `sendJson` |
| CORS | Chaque réponse porte `Access-Control-Allow-Origin: *`, `Access-Control-Allow-Methods: GET, POST, OPTIONS` et `Access-Control-Allow-Headers: Content-Type`. | `addCors` |
| Pré-requête | `OPTIONS` sur n'importe quel chemin : `204`, sans corps. | `handleNotFound` |
| Erreur | Corps `{"error": "<message>"}`, avec le statut `400` ou `404`. Les messages sont en anglais et ne servent qu'au diagnostic. L'application ne doit pas s'appuyer sur leur texte. | `sendError` |
| Route inconnue | Chemin inconnu **ou méthode non prévue** sur un chemin connu (par exemple `DELETE /api/led` ou `POST /api/sensors`) : `404 {"error":"Route not found"}`. Aucune route ne renvoie `405`. | `handleNotFound` |
| Corps des `POST` | Lu comme texte brut. L'en-tête `Content-Type` n'est pas vérifié. Corps absent : `400 Missing JSON body`. JSON mal formé : `400 Malformed JSON`. | `parseBody` |
| Délais | Le serveur traite une requête à la fois dans `loop()`. Une acquisition capteurs (toutes les 2 s) peut retarder légèrement la réponse. | `TTGO_IoT.ino` |

## Routes

| Méthode | Chemin | Corps envoyé | Succès | Erreurs | Effet | Handler |
|---|---|---|---|---|---|---|
| GET | `/api/status` | – | `200` état global | – | aucun | `handleStatus` |
| GET | `/api/sensors` | – | `200 {"sensors":[Capteur, …]}` | – | aucun | `handleSensors` |
| GET | `/api/sensor?id=<n>` | – | `200` Capteur | `400 Missing parameter: id` · `404 Sensor not found` | aucun | `handleSensor` |
| GET | `/api/led` | – | `200` Led | – | aucun | `handleGetLed` |
| POST | `/api/led` | `{"state":"on"\|"off"\|"toggle"}` | `200` Led après la commande | `400 Missing field: state` · `400 state must be on, off or toggle` | change la LED **et passe en mode manuel** | `handlePostLed` |
| POST | `/api/led/color` | `{"color":"RED"\|"GREEN"\|"BLUE"}` | `200` Led après la commande | `400 color must be RED, GREEN or BLUE` | change la couleur, pas l'état ni le mode | `handlePostColor` |
| GET | `/api/threshold` | – | `200` Seuil | – | aucun | `handleGetThreshold` |
| POST | `/api/threshold` | `{"sensor_id":1,"value":25,"direction":"above","enabled":true}` | `200` Seuil après la commande | voir [Seuil](#post-apithreshold) | remplace le seuil et active ou désactive le mode auto | `handlePostThreshold` |

## Objets renvoyés

### Capteur

```json
{ "id": 1, "name": "temp_1", "type": "temperature", "unit": "C", "value": 23.45, "timestamp": 12000 }
```

| Champ | Type | Sens |
|---|---|---|
| `id` | entier | Identifiant stable : `1`, `2`, `3`. |
| `name` | texte | `temp_1`, `light_1`, `vibration_1`. |
| `type` | texte | `temperature`, `light`, `vibration`. L'application doit afficher un type inconnu de façon générique. |
| `unit` | texte | `C` (degrés Celsius, sans le symbole °), `%`, ou `""` pour la vibration. |
| `value` | nombre **ou `null`** | Arrondi à 2 décimales. `null` signifie que la lecture est invalide (le firmware stocke `NAN`). `0` est une vraie mesure. |
| `timestamp` | entier | **Millisecondes écoulées depuis le démarrage de la carte** (`millis()`) au moment de la dernière lecture. Ce n'est pas une date. |

Capteurs du firmware :

| id | name | unit | Valeurs possibles | Quand `null` |
|---|---|---|---|---|
| 1 | `temp_1` | `C` | réel | NTC débranchée ou en court-circuit (tension à 0 ou à 3,3 V). |
| 2 | `light_1` | `%` | réel de 0 à 100 (borné) | jamais avec le code actuel |
| 3 | `vibration_1` | `""` | `0` ou `1` | jamais |

**Temps écoulé depuis le démarrage.** Les trois capteurs sont relus ensemble toutes les 2 s (`SENSOR_PERIOD_MS`), avec le même `timestamp`. Pour dater une mesure, l'application compare `timestamp` à `uptime_ms` de `/api/status`, ou date la réponse à sa réception. Le compteur **repart de 0 au redémarrage** de la carte, donc une valeur plus petite que la précédente signale un redémarrage. Il reboucle au bout d'environ 49 jours.

**Vibration.** `1` indique qu'au moins un front a été détecté depuis la lecture précédente, c'est-à-dire pendant les 2 s environ qui précèdent `timestamp`. Sinon la valeur vaut `0`.

### Led

```json
{ "state": "ON", "color": "GREEN", "mode": "MANUAL" }
```

| Champ | Valeurs |
|---|---|
| `state` | `"ON"` ou `"OFF"`, en majuscules. Les commandes acceptent `on`, `off` et `toggle` sans tenir compte de la casse. |
| `color` | `"RED"`, `"GREEN"` ou `"BLUE"`. Au démarrage : `GREEN`. |
| `mode` | `"MANUAL"` ou `"AUTO"`. Au démarrage : `MANUAL`. |

**Rouge temporaire sur vibration.** Quand une vibration est détectée, la LED physique s'allume **en rouge pendant 3 s** après la dernière vibration (`VIBRATION_ALERT_MS`), même si elle était éteinte, et l'écran affiche un visage crispé. Cette alerte **n'apparaît pas dans l'API** : `/api/led` continue de renvoyer l'état et la couleur choisis, par exemple `OFF` / `GREEN`. La LED revient ensuite à cet état. L'application ne doit donc pas considérer que la LED physique correspond toujours à `/api/led` pendant une alerte.

### Seuil

```json
{ "sensor_id": 1, "value": 25, "direction": "above", "hysteresis": 0.5, "auto_mode": false }
```

| Champ | Sens |
|---|---|
| `sensor_id` | Capteur surveillé. Au démarrage : `1`. |
| `value` | Seuil, dans l'unité de ce capteur. Au démarrage : `25`. |
| `direction` | `above` : LED allumée au-dessus du seuil. `below` : allumée en dessous. |
| `hysteresis` | Zone morte de 0,5 (`HYSTERESIS`). En mode `above`, la LED s'allume quand la valeur dépasse `value + 0.5`, s'éteint quand elle passe sous `value - 0.5`, et ne change pas entre les deux. Une mesure `null` ne change rien. |
| `auto_mode` | Booléen, même information que `mode` de la Led (`true` correspond à `AUTO`). |

### État global (`/api/status`)

```json
{
  "version": "1.0.0", "uptime_ms": 12345, "wifi_ip": "…", "wifi_rssi": -60, "free_heap": 200000,
  "led": { …Led… }, "threshold": { …Seuil… }
}
```

`wifi_ip` et `wifi_rssi` décrivent le réseau privé. Ils sont à masquer dans les captures versionnées (A02).

## `POST /api/threshold`

Les contrôles sont faits dans cet ordre. Au premier échec, la carte répond en erreur **sans rien modifier** : la configuration précédente est conservée (S6).

| Ordre | Contrôle | Erreur |
|---|---|---|
| 1 | Corps présent et JSON valide | `400 Missing JSON body` · `400 Malformed JSON` |
| 2 | `value` présent et numérique (entier ou réel, une chaîne `"25"` est refusée) | `400 Missing or invalid field: value` |
| 3 | `sensor_id` existant. S'il est absent, le capteur actuel est conservé. | `404 Sensor not found` |
| 4 | `value` compris entre -50 et 150, bornes incluses | `400 value out of range [-50, 150]` |
| 5 | `direction` vaut `above` ou `below`, sans tenir compte de la casse. Absente : la direction actuelle est conservée. | `400 direction must be above or below` |

En cas de succès, le seuil est remplacé et `auto_mode` prend la valeur de `enabled`. **Si `enabled` est absent, le mode auto s'active.** La LED est réévaluée aussitôt. La réponse est le Seuil confirmé, à utiliser comme état de référence.

La plage -50 à 150 s'applique quel que soit le capteur, même pour la lumière (0 à 100 %) et la vibration (0 ou 1).

## Changements d'état sans l'application

La LED et le mode peuvent changer sans que l'application ait envoyé de commande. C'est pourquoi l'état confirmé doit être relu (L06).

| Événement | Effet |
|---|---|
| Bouton gauche (GPIO 0) | Inverse la LED et passe en mode **manuel**. |
| Bouton droit (GPIO 35) | Active ou désactive le mode **auto**. |
| Mode auto, toutes les 2 s | La LED s'allume ou s'éteint selon le seuil et l'hystérésis. |
| `POST /api/led` | Passe toujours en mode manuel. |
| Vibration | Rouge temporaire, invisible dans l'API (voir [Led](#led)). |
| Redémarrage | Tout revient aux valeurs initiales : LED `OFF` `GREEN`, mode `MANUAL`, seuil `1` / `25` / `above`. Rien n'est sauvegardé. |

## Points d'attention pour l'application

- **`toggle` n'est pas idempotent.** Le renvoyer après un délai dépassé peut annuler la première commande si elle avait été reçue. Après un délai dépassé, relire `GET /api/led` plutôt que rejouer la commande (L03).
- **`state` n'a pas la même casse à l'envoi et en réponse.** L'application envoie `on`, `off` ou `toggle`, et reçoit `ON` ou `OFF`.
- **Les messages d'erreur sont destinés au diagnostic.** Il vaut mieux classer les erreurs d'après le statut (`400`, `404`) et afficher un message en français dans l'application.
- **`/api/sensor?id=abc`** renvoie `404 Sensor not found` et non `400` : l'identifiant est converti en `0`.
- **Tout n'est pas vérifié dans le corps.** Un champ `enabled` qui n'est pas un booléen (par exemple `"false"`) est ignoré, et `true` s'applique.

## Écarts relevés

| Élément | Code du firmware | Exemple ou capture | Statut |
|---|---|---|---|
| `light_1` à `null` | Impossible avec le code actuel, la valeur est bornée entre 0 et 100. | `api/exemples/sensors_synthetique.json` met `value: null` sur `light_1` pour tester l'affichage d'une mesure absente. | Volontaire, l'exemple est synthétique. Sur la carte, seule `temp_1` peut valoir `null`. |
| Alerte vibration | La LED physique est rouge, l'API renvoie l'état choisi. | – | Comportement du firmware, documenté ci-dessus. |
| Réponses réelles | – | Aucune capture disponible pour l'instant. | À compléter avec A02 (#16). |
