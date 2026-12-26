# Brouillons des premières issues Flutter

Le premier parcours et les lots suivants donnent les titres et descriptions des issues parents. Les responsables sont indiqués par rôle, à associer aux comptes GitHub de l’équipe. Remplacer les identifiants provisoires par les liens des issues une fois celles-ci ouvertes.

## Comment lire les dépendances

Une sous-issue représente un livrable assignable d’une issue parent. La relation GitHub **Bloqué par** indique un obstacle réel. Préciser dans la description de l’issue si l’obstacle empêche de commencer ou seulement d’intégrer ou de clôturer. Quand un lot peut avancer avec un faux dépôt, laisser ce travail démarrer et rendre bloquante la sous-issue d’intégration qui a besoin du vrai dépôt.

À l’état observé localement, le firmware implémente déjà `GET /api/sensors`. Le dossier `app/` est vide et le workflow Flutter attend `app/pubspec.yaml`. Aucun simulateur ni fichier de capture API n’a été trouvé. Les résultats matériels seront consignés après les essais du responsable.

## Premier parcours · Lire et afficher les capteurs (A1, A2, S1)

**Résultat parent** — Flutter affiche les capteurs renvoyés par `GET /api/sensors`. Le parcours fonctionne sur simulateur, puis sur la TTGO. La clôture du parent demande les preuves de ces deux essais.

Les identifiants ci-dessous sont provisoires. Sur GitHub, créer ces sous-issues sous le parent et remplacer les identifiants par les numéros réels.

| Sous-issue | Responsable proposé | Livrable | Dépendances nécessaires | Preuve à joindre |
|---|---|---|---|---|
| P0 · Initialiser Flutter dans `app/` | Coéquipier API/socle | Projet Flutter minimal avec `pubspec.yaml`, point d’entrée et cible choisie. | Version Flutter et cible convenues avec l’équipe. | Sortie du workflow Flutter montrant que les contrôles se sont exécutés avec succès. |
| P1 · Définir l’interface de lecture des capteurs | Coéquipier API/socle, avec le coéquipier capteurs | Modèle et signature du dépôt de lecture. Exemple JSON synthétique versionné au format de `GET /api/sensors`, avec une valeur numérique et une mesure `null`. | `api_handlers.h` est déjà disponible. Aucun ticket préalable. | Lien vers l’interface, l’exemple JSON et la décision écrite de l’équipe. |
| P2 · Charger et décoder la liste | Coéquipier API/socle | Service HTTP injectable et implémentation du dépôt pour la liste. | P1 pour coder sur l’interface convenue. P0 pour exécuter les tests dans `app/`. | Résultat du test avec client HTTP injecté qui vérifie la route, le décodage de la liste et la conservation de `null`. |
| P3 · Afficher la liste | Coéquipier capteurs | Écran de liste alimenté par l’interface de dépôt, avec un faux dépôt pour les tests. | P1 pour coder sur l’interface convenue. P0 pour exécuter les tests dans `app/`. | Résultat du test de widget qui vérifie la valeur, l’unité et l’affichage d’une mesure absente. |
| PS · Servir la liste dans le simulateur | Coéquipier API/socle | Serveur minimal avec commande de lancement documentée et `GET /api/sensors` alimenté par l’exemple synthétique. | P1 pour servir le format convenu. | Commande de lancement et sortie de `curl -i` montrant le statut 200 et le JSON attendu. Inclure les en-têtes utiles si la cible est Web. |
| P4 · Intégrer le premier parcours Flutter | Coéquipier API/socle, avec le coéquipier capteurs | Point d’entrée reliant l’écran au dépôt HTTP avec adresse configurable. | P2 et P3 pour brancher l’application. PS pour vérifier le parcours sur simulateur. | Commit, plateforme, commande de lancement et résultat observé. Lancer l’app contre le simulateur et vérifier que la liste correspond au JSON servi. |
| P5 · Vérifier la liste sur TTGO | Responsable du projet | Capture brute de `GET /api/sensors` et résultat S1 dans le tableau de validation. | TTGO accessible pour la capture, réalisable dès maintenant. Version intégrée issue de P4 pour l’essai Flutter. | Réponse `curl -i` de la carte et fiche d’essai avec commit, plateforme et résultat. Lancer l’app contre la carte et vérifier que la liste et une mesure datée correspondent à la réponse réelle. |

Consigner la plateforme, la version Flutter et la répartition des lots dans l’issue parent. P0 et P1 peuvent commencer en parallèle. PS peut avancer dès P1. Le responsable peut aussi capturer les autres routes retenues dès qu’il a accès à la carte. Fermer chaque sous-issue quand son livrable et sa preuve sont disponibles.

## Lots suivants · sous-issues prêtes à ouvrir

Chaque ligne est une sous-issue GitHub. Assigner un auteur, copier le livrable et la preuve, puis remplacer les identifiants par les liens GitHub. Les essais locaux font partie du ticket de l’auteur. La colonne « Prérequis » distingue un contrat ou un composant nécessaire à l'intégration du travail qui peut avancer avec une doublure.

Légende des responsables : **API** = coéquipier API/socle, **écrans** = coéquipier capteurs, **toi** = responsable des commandes, de la dernière revue et de tous les essais sur TTGO. La répartition est une proposition à confirmer dans l’issue de démarrage.

### Parent A · Contrat, accès HTTP et simulateur (A1, D1, D3)

Inclure P1, P2 et PS comme références dans la description de ce parent. Leur progression est déjà suivie sous le premier parcours.

| Sous-issue | Auteur | Livrable | Prérequis et travail parallèle | Preuve à joindre |
|---|---|---|---|---|
| A01 · Documenter les routes de l’ESP32 | API | Tableau des méthodes, chemins, corps, statuts, unités, erreurs et effets. Décrire le temps écoulé depuis le démarrage, `null`, la forme de l’état LED et le rouge temporaire sur vibration. | Le firmware suffit pour un brouillon. A02 confirme les réponses réellement servies. | Contrat avec référence aux handlers et écarts relevés entre le code et les captures disponibles. |
| A02 · Capturer les réponses réelles | Toi | Une réponse HTTP réelle par méthode et route utilisée, et une erreur. Identifie requête, statut et provenance. Réutilise la capture de P5. | Peut commencer dès que la TTGO répond. Le simulateur et Flutter peuvent avancer entre-temps. | Captures `curl -i` versionnées et vérifiées, sans identifiants ni informations de réseau privées. |
| A03 · Décoder les réponses invalides | API | Erreurs typées pour JSON malformé, champ manquant, type inattendu et liste vide. Rejouer les captures quand elles arrivent. | P2 pour intégrer le décodage. Travail initial avec réponses synthétiques, puis A02 pour le contrôle des captures. | Tests nommés sur les quatre cas et sur les réponses de référence, exécutables hors réseau. |
| A04 · Étendre le simulateur au détail et aux incidents | API | Simuler détail capteur, délai, erreur et indisponibilité, avec scénario reproductible. Vérifier les en-têtes si la cible est Web. | Bloqué par PS pour livrer l’extension du serveur. Préparer les réponses à partir du firmware et du contrat A01 en parallèle. | Commandes de lancement et requêtes qui produisent un détail valide, une erreur et un délai volontaire. |
| A05 · Simuler LED et seuil avec état | API | Étendre le même serveur avec la lecture et les commandes LED et seuil, y compris le passage en manuel et un refus de seuil. | Bloqué par PS pour livrer l’extension du serveur. Préparer les réponses et transitions à partir du firmware et du contrat A01 en parallèle. | Scénario HTTP qui lit l’état, le modifie, le relit, puis vérifie la conservation du seuil après un refus. |
| A06 · Classer les échecs HTTP et fixer le délai | API | Politique de délai documentée et résultat typé pour transport, délai, statut et contenu. | P2 pour brancher la politique. Les cas peuvent être écrits avec un faux client. | Tests qui provoquent les quatre erreurs et vérifient le type remonté au dépôt. |

### Parent D · Configuration et continuité de service (D1, D2, D3, S2, S8)

| Sous-issue | Auteur | Livrable | Prérequis et travail parallèle | Preuve à joindre |
|---|---|---|---|---|
| D01 · Configurer l’adresse de la carte | API | Adresse configurable sans recompilation, vérifiée avant usage et message en cas de saisie invalide. Documenter le mécanisme choisi. | P0 pour brancher l’écran ou le paramètre, et PS pour prouver le lancement contre le simulateur. La validation de l’adresse est testable à part. | Tests sur adresse valide et invalide, puis un lancement contre le simulateur avec une adresse configurable. |
| D02 · Persister la dernière copie des mesures | API | Stockage injectable par adresse de carte, avec valeurs et date. Une copie corrompue est traitée comme absente. | P1 donne le modèle. Stockage en mémoire possible indépendamment du service HTTP. | Tests sur écriture, lecture, changement d’adresse et copie corrompue. |
| D03 · Démarrer hors ligne avec la dernière copie | Écrans | Afficher les dernières mesures datées et le statut ancien, avec nouvelle tentative possible. Sans copie disponible, afficher l’erreur et l’action de reprise. | Définir l’état d’écran en parallèle de D02 avec un faux dépôt. D02 est requis pour l’essai intégré. | Tests de widget des deux démarrages hors ligne, avec et sans copie (S2). |
| D04 · Espacer les tentatives et reprendre | API | Sous échecs répétés, augmenter l’attente jusqu’à un plafond. Reprendre après succès ou demande de nouvelle tentative. | A06 pour l’intégration réseau. Développer avec erreurs injectées et horloge simulée. | Test déterministe sur plusieurs délais et un succès final. Rejouer S8 sur simulateur. |
| D05 · Assembler et documenter les dépendances | API | Injecter client HTTP, dépôt, stockage et horloge. Expliquer le choix d’état et dessiner l’architecture et une séquence LED avec les vraies classes. | P0 pour le branchement. Le diagramme de séquence aboutit après L02 et L03. | Pointeurs vers la composition et les classes. Tests remplaçant les dépendances. Diagrammes comparés au code. |

### Parent E · Capteurs, historique et accessibilité (A2, A3, E1, E2)

| Sous-issue | Auteur | Livrable | Prérequis et travail parallèle | Preuve à joindre |
|---|---|---|---|---|
| E01 · Préparer la navigation et la mise en page | Écrans | Navigation mesures, LED, seuil et historique, avec comportement défini en fenêtre étroite et large. | P0 pour intégrer. Utiliser des écrans provisoires sans attendre les lots de commande. | Démonstration des destinations et de la mise en page aux deux largeurs. |
| E02 · Gérer les états de la liste de capteurs | Écrans | Chargement, erreur avec Réessayer, liste vide, valeur absente et type inconnu générique. | P1 pour les modèles. Partir de la liste P3 et tester avec un faux dépôt. | Tests de widget sur chargement, erreur et reprise, liste vide, type inconnu et mesure absente (S3). |
| E03 · Afficher le détail d’un capteur | Écrans | Navigation liste → détail avec identifiant, type, valeur, unité et date ou âge. | P3 pour intégrer la navigation depuis la liste. Une fois l’interface du détail convenue, développer avec un faux dépôt avant A04. | Test de navigation depuis une liste de deux capteurs. Vérifier que l’identifiant sélectionné est celui du détail. |
| E04 · Rafraîchir sans masquer les mesures | Écrans | Rafraîchissement manuel et périodique justifié. Conserver les valeurs visibles pendant l’attente, puis marquer anciennes en cas d’échec. | P3 pour brancher. Développer les transitions avec un faux dépôt. | Test avec une requête suspendue, une erreur puis un succès, et vérification de la date actualisée (S7). |
| E05 · Empêcher le chevauchement et arrêter le sondage | Écrans | Éviter les lectures simultanées du même type et arrêter les minuteries quand l’écran est fermé ou l’application masquée. | E04 pour intégrer le contrôle des lectures et des minuteries. Tester avec une doublure avant l’intégration du réseau et de D04. | Test avec horloge contrôlée et lecture non terminée. Aucun deuxième appel pendant l’attente ni en arrière-plan. |
| E06 · Construire l’historique de session | Écrans | Série bornée par capteur, horodatage, trous en cas de coupure et règle de taille justifiée. | P1 pour les données. Tester le stockage des points sans attendre le graphique. | Test sur éviction, séparation des capteurs et trou après coupure. |
| E07 · Tracer l’historique | Écrans | Graphique avec axes, unités, dates et information qu’il couvre la session en cours. | Données fictives pour commencer. E06 requis pour l’intégration. | Essai avec deux séries et une coupure montrant le trou, puis capture de l’écran. |
| E08 · Vérifier l’accessibilité des écrans | Écrans | Libeller les boutons icônes, distinguer les états par texte ou icône et corriger la mise en page au zoom. | E01 pour tester l’écran initial. Vérifier aussi les états finaux au fil des PR. | Test Flutter des cibles, libellés et contrastes sur au moins un écran, et résultat à 200 %. |

### Parent L · LED, seuil et état confirmé (B1, B2, C1, C2, S4–S6)

| Sous-issue | Auteur | Livrable | Prérequis et travail parallèle | Preuve à joindre |
|---|---|---|---|---|
| L01 · Définir l’interface des commandes et l’état partagé | Toi | Signatures Dart pour lire l’état LED, commander et lire ou modifier le seuil. Décider comment le mode et l’état confirmé circulent. | Lire les handlers existants. Peut avancer en parallèle de P0 et P1. | Interface proposée et choix consignés, incluant la réponse des commandes et les unités par capteur. |
| L02 · Brancher les routes LED et seuil | Toi | Modèles, appels HTTP et décodage pour lecture et commandes. Utiliser le service injectable commun. | L01 et interface HTTP de P2. Tester avec fausses réponses sans matériel ni simulateur. | Test sur la méthode, la route, le corps et le décodage de la réponse renvoyée. |
| L03 · Gérer une commande LED en cours | Toi | États en cours, confirmé et échec. Ignorer le double appui et prévoir une relecture après délai dépassé ou afficher état inconnu. | L01. Développer avec un faux dépôt en parallèle de L02. | Tests succès, erreur et double appui, plus un délai dépassé sans rejeu de `toggle` (S4–S5). |
| L04 · Construire le formulaire de seuil | Toi | Choisir le capteur et son unité, saisir une valeur finie de -50 à 150, sens et activation. Expliquer les valeurs invalides. | L01 et format capteur P1. Le formulaire ne dépend pas encore du service. | Tests de valeurs limites, valeur invalide et formulaire utilisable au clavier et au lecteur d’écran (S6). |
| L05 · Conserver le seuil confirmé en cas de refus | Toi | Envoyer le seuil, afficher l’attente et conserver l’ancienne config si l’API refuse. Mettre à jour à partir de la réponse confirmée. | L01 et L04. Faux dépôt avant intégration avec L02. | Tests refus et succès, avec contrôle du message et des valeurs visibles (S6). |
| L06 · Resynchroniser le mode et l’état LED | Toi | Relire l’état après passage en manuel, commande externe ou franchissement du seuil. Afficher le mode réellement confirmé. | L03 et L05 pour intégrer. Tester avec transitions simulées avant la TTGO. | Scénario simulé où un état externe est relu et visible, sans inventer une confirmation locale. |
| L07 · Intégrer le parcours commandes sur simulateur | Toi | Parcours LED et seuil relié à l’API simulée, accessible depuis l’application. | Bloqué pour l’intégration par A05, L02, L03, L05 et L06. | Version, lancement et preuves des quatre cas : LED acceptée, commande échouée, seuil localement invalide et seuil refusé par l’API. |

### Parent V · Recette, version release et rendu (F1, F2)

Ouvrir les tickets de recette dès la préparation des scénarios. Ils se ferment lorsque les preuves sont disponibles. P5 couvre le premier essai S1 sur la TTGO. Les tests de lot restent dans les PR de leurs auteurs.

| Sous-issue | Auteur | Livrable | Prérequis | Preuve à joindre |
|---|---|---|---|---|
| V01 · Vérifier les mesures et le rafraîchissement sur TTGO | Toi | Essai du détail et du rafraîchissement matériel après le premier parcours. | P5, E03, E04 et dépôt branché à la vraie API. | Commit, plateforme, étapes et résultat. Couvrir le capteur de lumière, rafraîchir et relever la valeur datée (S7). |
| V02 · Vérifier LED et seuil sur TTGO | Toi | Essai des commandes LED et du franchissement du seuil. | L07 et version reliée à la TTGO. | Comparer chaque commande à la LED physique, provoquer un échec, puis franchir la bande d’hystérésis et relever état confirmé et mode (S4–S6). |
| V03 · Vérifier coupure et reprise sur TTGO | Toi | Essai de coupure pendant rafraîchissement, redémarrage hors ligne et retour de la carte. | D03, D04 et E05 intégrés. | Relevé des valeurs anciennes, du délai de nouvelle tentative et de la reprise sans redémarrage (S2 et S8). |
| V04 · Exécuter les contrôles depuis une copie propre | API | Vérifier le format, l’analyse et les tests sans carte, simulateur ni réseau pour les tests eux-mêmes. | Exécuter les contrôles finaux après l’intégration de P4, A03, D01, D03–D05, E02, E03, E05, E07, E08 et L07. Chaque lot passe déjà ses contrôles dans sa PR. | Commandes, journaux de CI ou locaux et SHA de la version vérifiée. |
| V05 · Valider et documenter la release | Toi | Construire la release de la plateforme choisie, l’essayer sur la TTGO et reporter les preuves S1–S8. | V01–V04 pour le bilan final. La commande de compilation se vérifie plus tôt. | Version, plateforme, commande de build, essai réel et tableau rempli distinguant carte, simulateur et test. |
| V06 · Préparer une démo et un README reproductibles | Écrans, avec toi pour la prise de vue TTGO | Préparer le script vidéo, la procédure d’installation et de test, la configuration et les limites. Filmer les scénarios du sujet sur la version validée. | Script et procédures démarrables tôt. Vidéo sur carte après validation de la release dans V05. | README vérifié depuis une copie propre et lien de démo lisible par le correcteur. |
| V07 · Finaliser le compte-rendu et le dépôt Moodle | Toi, avec relecture de l’équipe | Rapport A–M, README PDF, `AUTHORS`, API et captures, simulateur, sources ou lien autorisé, vidéo et archive au format demandé. | Preuves des lots pour compléter au fil de l’eau. V05 et V06 pour la remise. | Vérification de l’archive, accès au dépôt et à la vidéo, et cohérence entre les documents et la release. |

### Ordre de lancement conseillé

| Auteur | Peut prendre maintenant | Peut avancer ensuite sans carte |
|---|---|---|
| API | P0, P1 et A01 | P2, PS, A03, A06, D01 et D02, puis le reste du simulateur et de la reprise. |
| Écrans | Participer à P1 et préparer E01 | P3, E02, E03 et E06 avec faux dépôt, puis rafraîchissement, graphique et accessibilité. |
| Toi | A02 et L01 | L03, L04 et L05 avec faux dépôt, puis intégration et séances de recette. |

Ouvrir les prochains tickets quand leur auteur a une preuve claire à livrer. Une PR d'écran peut être relue et fusionnée avec son faux dépôt. L'issue de branchement HTTP et l'essai sur carte restent suivis séparément. Chaque étudiant écrit les tests de son lot. Tu fais la dernière revue des PR de tes coéquipiers et tous les essais réels.
