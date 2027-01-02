# app

Application Flutter qui lit les capteurs de la TTGO et pilote sa LED.

## Lancer

```bash
cd app
flutter pub get
flutter run -d chrome
```

Au premier lancement, l'application demande l'adresse de la carte. Pour la pré-remplir, par exemple avec le simulateur (`simulator/README.md`) :

```bash
flutter run -d chrome --dart-define=TTGO_URL=http://localhost:8080
```

Une adresse déjà enregistrée dans l'application passe avant `TTGO_URL`. L'adresse se change ensuite avec le bouton « Adresse de la carte », dans la barre de l'écran Capteurs.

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

## Rafraîchissement et nouvelles tentatives

L'écran Capteurs relit la carte toutes les **5 s**. Une seule lecture est programmée à la fois : la suivante part une fois la précédente terminée.

Quand les échecs se suivent, l'attente s'allonge jusqu'à **30 s** (`lib/sensors/retry_backoff.dart`) : 5, 10, 20, 30, 30 s… L'écran affiche le délai de la prochaine tentative. Une carte absente ne reçoit donc plus qu'une requête toutes les 30 s, et son retour est détecté au plus 30 s plus tard. « Rafraîchir » ou « Réessayer » lit tout de suite, sans attendre. Après un succès, le rythme revient à 5 s.
