# TP Flutter IoT · de la première connexion à GitHub à ta première PR

Ce tutoriel est destiné aux personnes qui vont contribuer à l’application. **Ton programme pour la première séance** consiste à récupérer le dépôt, prendre une tâche, pousser une petite modification et la faire relire. Ton compte GitHub et ton propre environnement de travail suffisent pour cette séance. Chacun peut utiliser le LLM de son choix pour le code.

## 1. Récupère le projet une seule fois

1. Accepte l’invitation au dépôt GitHub. Vérifie que tu peux ouvrir les onglets **Code**, **Issues** et **Pull requests**.
2. Sur GitHub, clique **Code** et copie l’adresse HTTPS du dépôt. Dans un terminal, place-toi dans le dossier où tu gardes tes projets, puis lance la commande ci-dessous en remplaçant l’adresse d’exemple.
3. Entre dans le dossier créé par Git. Son nom est le dernier mot de l’adresse, sans `.git`.

```bash
git clone https://github.com/ORGANISATION/DEPOT.git
cd DEPOT
git status
```

**Git** est l’outil qui enregistre les versions sur ton poste. **GitHub** héberge la copie partagée. Un **dépôt** contient les fichiers et leur historique. **Cloner** signifie en récupérer une copie locale.

## 2. Fais une première PR d’essai, ensemble

Le responsable ouvre une issue d’essai par personne et vous faites le premier passage ensemble. Prenons l’exemple de l’issue **#12**. Une **issue** est une fiche GitHub avec une tâche, un responsable et le résultat attendu. Le résultat de cet essai sera une petite note dans `docs/essai-12.md`. Utilise le numéro de ton issue dans le nom du fichier et dans les commandes.

Depuis la racine du dépôt, commence sur **`main`**, la branche commune. `git pull --ff-only` met ta copie de `main` à jour depuis GitHub et s’arrête si ta branche locale a divergé. Crée ensuite une **branche**, l’espace dans lequel tu fais les changements de ta tâche.

```bash
git status
git switch main
git pull --ff-only
git switch -c essai/12-premiere-pr
```

Si `git status` montre déjà des fichiers modifiés ou si Git refuse une commande, arrête-toi et montre le message au responsable. Vous pourrez choisir quoi conserver avant de continuer.

Crée `docs/essai-12.md` dans ton éditeur. Écris ton prénom et une phrase sur ce que tu vas prendre en charge. Enregistre le fichier, puis saisis :

```bash
git status
git add docs/essai-12.md
git diff --staged
git commit -m "Ajoute ma note de démarrage"
git push -u origin essai/12-premiere-pr
```

`git status` montre les fichiers modifiés. `git add` sélectionne les changements du prochain **commit**, qui enregistre une version locale avec un message. `git diff --staged` montre exactement ce que tu vas enregistrer. Le **push** envoie ton commit vers GitHub. `origin` est le nom habituel du dépôt distant. `-u` relie ta branche locale à sa branche sur GitHub pour les pushs suivants.

## 3. Ouvre la PR et demande une relecture

Une **pull request**, ou **PR**, demande d’intégrer ta branche dans `main`. Sur GitHub :

1. Clique **Compare & pull request** après le push. Si le bouton n’apparaît pas, ouvre **Pull requests → New pull request**. Choisis `main` côté **base** et ta branche `essai/12-premiere-pr` côté **compare**.
2. Donne un titre clair, puis mets `Closes #12` dans la description pour relier la PR à l’issue et la fermer à la fusion. Indique ce que tu as ajouté et ce que tu as vérifié. Pour cet essai, tu peux écrire « J’ai vérifié que seul mon fichier a été ajouté dans le diff. »
3. Clique **Create pull request**, puis ajoute un coéquipier dans **Reviewers**. Ouvre **Files changed** avec lui. Le **diff** est l’affichage des lignes ajoutées ou supprimées.
4. Si le coéquipier te demande de reformuler ta phrase, modifie le même fichier, fais un nouveau commit et pousse sur la **même branche**. Puis réponds dans la PR. GitHub y ajoute automatiquement le nouveau commit.

```bash
git add docs/essai-12.md
git diff --staged
git commit -m "Précise ma tâche"
git push
```

Après approbation par ton coéquipier, un étudiant habilité lance le **merge**, la fusion dans `main`. Tout le monde pourra récupérer le changement en mettant sa copie de `main` à jour. La première PR s’arrête ici.

## 4. Reprends le même cycle sur le vrai projet

1. Dans **Issues**, choisis avec l’équipe **une seule tâche** pour commencer. Par exemple, « Afficher la liste des capteurs ». Avant d’écrire, note le résultat attendu dans l’issue, par exemple « Affiche les capteurs de `GET /api/sensors`, montre une mesure absente clairement et propose de réessayer si l’API échoue. »
2. Mets `main` à jour, crée une branche par tâche, puis développe dans `app/`. Écris les tests de ton lot et utilise les assistants locaux de ton choix. Quand le projet Flutter est présent, ouvre le terminal dans `app/`, exécute les commandes ci-dessous et lance tes essais avec les réponses de référence ou le simulateur. Si un essai sur carte est utile, décris le scénario attendu dans la PR. Le responsable le réalisera pendant une séance matérielle.
3. Pousse la branche et ouvre une **Draft pull request** si tu veux montrer un travail encore en cours. Quand les critères sont remplis et les tests faits, passe la PR à **Ready for review**.
4. Dans la description, indique l’issue, le résultat, les commandes exécutées et ce que tu as observé. Si tu as changé une route API ou un comportement commun, explique le choix dans l’issue, pour que tout le monde puisse le retrouver. Vos échanges personnels avec vos LLM restent privés.
5. Quand ta PR est prête, demande au responsable sa dernière vérification. Il relit le changement et les résultats des tests. Tu peux poursuivre une autre tâche indépendante pendant ce temps. Quand le responsable est lui-même auteur, un coéquipier relit sa PR.

Depuis la racine du dépôt, quand `app/pubspec.yaml` existe :

```bash
cd app
flutter pub get
dart format lib test
flutter analyze
flutter test
```

La **CI** est le contrôle automatique exécuté par GitHub Actions. Regarde les résultats sous **Checks** dans la PR. Si un contrôle échoue, ouvre son journal, corrige sur ta branche et repousse. Après les contrôles et la vérification finale, la PR peut être fusionnée.

### Si tu bloques

Écris dans l’issue le résultat attendu, les étapes qui déclenchent le problème, le message d’erreur et ce que tu as déjà essayé. Si ta branche existe, donne le lien de la PR. Masque les identifiants Wi-Fi et les jetons. Un **conflit Git** veut dire que Git a besoin d’aide pour réunir deux modifications. Si tu en rencontres un, joins le message dans la PR et résous-le avec la personne qui a modifié les mêmes lignes.
