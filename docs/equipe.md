# Comment on travaille sur le TP Flutter

Le projet avance sur trois postes, avec **une seule TTGO**. Deux personnes peuvent développer et tester sans matériel. Le responsable, qui a la carte, confirme ensuite que la version intégrée fonctionne sur le vrai système.

## Avant de développer en parallèle

1. **Convenez du contrat de départ.** Les routes actuelles du firmware dans `api_handlers.h` servent de référence. Fixez la forme des modèles Dart, les interfaces entre les lots et la plateforme de démo. Inscrivez les décisions dans l’issue de démarrage.
2. **Donnez à chacun un moyen de travailler sans carte.** Préparez un premier exemple JSON et une doublure injectable ou un simulateur. Utilisez des exemples synthétiques identifiés comme tels dès le départ. Le responsable ajoute les réponses réelles quand il fait ses captures. Elles servent ensuite à vérifier le contrat et à compléter le rendu.
3. **Répartissez des lots indépendants.** Proposition à confirmer par l’équipe.

| Lot | Responsabilité |
|---|---|
| API Flutter et simulateur | Client HTTP, modèles, délais, reprise et données de test. |
| Écrans capteurs | Liste, détail, historique et accessibilité. Les écrans peuvent avancer avec un faux dépôt qui respecte l’interface convenue. |
| Commandes et recette matérielle | LED, seuil et mode côté Flutter. Le responsable capture les réponses de l’ESP32 et réalise tous les essais sur carte. |

## Pour chaque tâche

1. **Prends une issue et crée une branche.** Une issue courte suffit. Elle indique le résultat attendu et un moyen de le vérifier. À tout moment, tu peux pousser ta branche et ouvrir une PR brouillon pour montrer l’avancement.
2. **Code et écris les tests de ton lot sur ton poste.** Chaque étudiant choisit ses assistants locaux, relit le code et les tests, les exécute et pousse ses propres commits. Les cas normaux et les erreurs se testent avec le simulateur ou des doublures.
3. **Ouvre une PR quand le changement est prêt.** Lie l’issue et indique le résultat, les contrôles exécutés et les limites éventuelles. Si un essai sur carte est utile, laisse une note courte avec le scénario et le résultat attendu. Le responsable reprend ces notes lors de sa prochaine séance.
4. **Demande la vérification finale du responsable.** Sur chaque PR prête, il relit le diff et vérifie les résultats des contrôles avant la fusion. Tu peux commencer une autre tâche indépendante depuis `main` pendant cette revue. Un coéquipier relit les PR du responsable.

Le responsable peut s’appuyer sur un agent pour sa revue. L’auteur garde la responsabilité du code et des tests de sa PR. Les décisions et les actions GitHub appartiennent aux étudiants.

## Validation et remise

Le responsable regroupe les essais sur carte à deux moments utiles. D’abord, quand un premier parcours fonctionne sur simulateur, il vérifie qu’une mesure passe de la TTGO à l’écran. Avant le rendu, il vérifie les scénarios matériels **S1–S8 concernés** sur la version release. Il note le commit testé, la plateforme et les résultats dans le [tableau du TP](tp-flutter.md). Les autres peuvent fournir des scénarios reproductibles et poursuivre le développement pendant ces séances.

- [Première contribution sur GitHub](tuto-etudiants.md) · Tutoriel à envoyer aux deux autres étudiants.
