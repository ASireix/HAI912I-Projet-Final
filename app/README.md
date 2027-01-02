# app

Application Flutter qui lit les capteurs de la TTGO et pilote sa LED.

## Adresse de la carte

L'adresse se règle dans l'application, **sans recompiler**, depuis l'écran « Adresse de la carte » (`lib/config/card_address_page.dart`).

- **Vérification avant usage** (`lib/config/card_address.dart`). L'adresse saisie est refusée avec un message sous le champ si elle est vide, contient un espace, n'est pas en `http://` ou `https://`, contient un chemin (`/api/...`), une IPv4 incomplète, un nom de machine invalide ou un port hors de 1 à 65535. Sans schéma, `http://` est ajouté. Une adresse valide est réduite à `schéma://hôte[:port]`. Une saisie refusée ne remplace pas l'adresse déjà enregistrée.
- **Conservation** (`lib/config/card_address_store.dart`). L'adresse est enregistrée sur l'appareil avec `shared_preferences` (clé `card_address`) et relue au lancement. Une valeur enregistrée illisible est ignorée, comme si aucune adresse n'était enregistrée.

| Cible | Adresse |
|---|---|
| Carte TTGO | `http://<IP affichée sur le moniteur série>` |
| Simulateur, application Web ou desktop | `http://localhost:8080` |
| Simulateur, émulateur Android | `http://10.0.2.2:8080` |

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Dernière copie des mesures

Pour démarrer hors ligne, la dernière liste de mesures reçue est conservée **séparément pour chaque carte** (`lib/offline/snapshot_store.dart`), dans `shared_preferences` sous la clé `snapshot:<adresse>`. Changer d'adresse ne montre donc jamais les mesures d'une autre carte.

La copie contient les capteurs au format de `GET /api/sensors` et la **date de réception** (`saved_at`, en UTC), puisque la carte ne donne que le temps écoulé depuis son démarrage. Une copie illisible, incomplète ou d'un autre format (`version`) est traitée comme absente.
