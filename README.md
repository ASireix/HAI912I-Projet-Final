# API REST ESP32 TTGO T-Display

## Installation
1. Arduino IDE : ajouter la carte ESP32 (Espressif), choisir **ESP32 Dev Module**.
2. Bibliothèques : **TFT_eSPI**, **ArduinoJson** (v7).
3. Dans `TFT_eSPI/User_Setup_Select.h` : commenter `#include <User_Setup.h>` et décommenter `#include <User_Setups/Setup25_TTGO_T_Display.h>`.
4. Renseigner `secrets.h` (SSID / mot de passe).
5. Choisir le capteur de température dans `config.h` (`TEMP_SENSOR_TYPE`).
6. Téléverser, ouvrir le moniteur série à 115200 bauds (résultats des tests + IP).

## Câblage
| Composant | Montage | GPIO |
|---|---|---|
| Thermistance NTC | 3.3V – 10k – **GPIO** – NTC – GND | 33 |
| (ou TMP36) | +3.3V / sortie / GND | 33 |
| Photorésistance | 3.3V – LDR – **GPIO** – 10k – GND | 32 |
| Contact de vibration Adafruit 2384 | **GPIO** – contact – GND (pull-up interne) | 21 |
| LED RGB anode commune | anode → 3.3V, R/G/B via résistance | 25 / 26 / 27 |
| Bouton gauche (intégré) | allume/éteint la LED | 0 |
| Bouton droit (intégré) | mode auto on/off | 35 |

Le capteur `vibration_1` est disponible via `GET /api/sensor?id=3`. La valeur `1` indique qu'au moins un front a été détecté pendant le dernier intervalle d'acquisition (environ 2 s). La valeur `0` indique qu'aucun front n'a été détecté pendant cet intervalle.

Pour tester le montage, tapoter le capteur. La LED passe au rouge et un visage crispé s'affiche pendant 3 s après la dernière vibration. Le moniteur série à 115200 bauds indique `vibration=1` pour l'intervalle concerné, puis `0` après un intervalle sans vibration.

## Endpoints
| Méthode | URL | Corps | Rôle |
|---|---|---|---|
| GET | `/api/status` | – | état global |
| GET | `/api/sensors` | – | liste des capteurs |
| GET | `/api/sensor?id=1` | – | un capteur |
| GET | `/api/led` | – | état LED |
| POST | `/api/led` | `{"state":"on"\|"off"\|"toggle"}` | contrôle manuel |
| POST | `/api/led/color` | `{"color":"RED"\|"GREEN"\|"BLUE"}` | couleur |
| GET | `/api/threshold` | – | seuil actuel |
| POST | `/api/threshold` | `{"sensor_id":1,"value":25,"direction":"above","enabled":true}` | mode auto |

Erreurs : `400` (JSON invalide / champ manquant), `404` (capteur ou route inconnus).

Contrat détaillé (objets, erreurs, effets, états hors application) : [`api/contrat.md`](api/contrat.md).

Exemple : `curl -X POST http://<IP>/api/led -H "Content-Type: application/json" -d '{"state":"toggle"}'`

## Projet Flutter en équipe

La [feuille de route du TP](docs/equipe.md) réunit le démarrage avec Codex CLI, les étapes GitHub, les lots, la validation sur carte et le rendu.
