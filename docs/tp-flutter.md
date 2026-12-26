# Projet Flutter HAI912I · critères et essais

Le sujet et son annexe se trouvent dans `Projet Final Flutter/Sujet` sur le poste du responsable. Chaque membre peut récupérer les PDF depuis le cours. [Guide d’équipe](equipe.md)

## Découpage du sujet

| Lot | Critères | Résultat attendu |
|---|---|---|
| Contrat, réponses et simulateur | A1 | Documenter les routes utilisées, enregistrer une réponse réelle par route et au moins un exemple d’erreur. Le responsable fournit les captures, le lot API maintient le simulateur. |
| Capteurs, mesures, historique et accessibilité | A2–A3, E1–E2 | Découvrir les capteurs, afficher le détail et les mesures datées, rafraîchir sans requête concurrente, traiter l’absence et l’ancienneté des valeurs, afficher un historique borné et vérifier l’accessibilité. |
| Commandes de LED, seuil et mode | B1–B2, C1–C2 | Gérer l’attente, la confirmation et l’échec, empêcher les doubles envois, valider le seuil et afficher la configuration confirmée. |
| Socle Flutter et accès à la carte | D1–D3 | Séparer interface, état, dépôt et accès réseau, configurer et conserver l’adresse, dater la copie locale, gérer les délais et la reprise. |
| Tests, carte réelle, release et rendu | F1–F2 | Chaque membre teste son lot localement. Le responsable réalise les essais matériels et les vérifications de la version release avec la carte. |

## Validation S1–S8

Chaque étudiant peut renseigner les preuves locales ou sur simulateur de son lot. Le responsable renseigne les résultats sur carte pour les étapes qui le demandent. Indiquer la méthode, la plateforme, la version testée et le résultat.

| Situation | Comportement attendu | Plateforme, preuve et résultat |
|---|---|---|
| S1 · lancement, carte joignable | Chargement puis découverte des capteurs. | À vérifier |
| S2 · démarrage sans carte | Message, possibilité de réessayer et valeurs datées si disponibles. | À vérifier |
| S3 · mesure absente ou invalide | Affichage explicite pour le capteur concerné. | À vérifier |
| S4 · commande acceptée | En cours, une seule requête, puis état confirmé. | À vérifier |
| S5 · commande échouée | Message d’erreur et état présenté comme confirmé uniquement après validation. | À vérifier |
| S6 · seuil invalide ou refusé | Erreur visible et configuration précédente préservée. | À vérifier |
| S7 · rafraîchissement | Valeurs toujours visibles, requêtes sans chevauchement. | À vérifier |
| S8 · retour de la carte | Valeurs à jour après reprise automatique ou manuelle. | À vérifier |

