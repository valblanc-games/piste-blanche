# Piste blanche, l'appli iPhone

Ce dossier contient tout ce qu'il faut pour fabriquer l'appli. Aucun module extérieur n'est utilisé :
le jeu est dans `www`, et quatre petits fichiers Swift s'occupent du plein écran, des vibrations,
de Game Center, de l'achat et de la copie de la sauvegarde.

## Ce qu'il contient

| Dossier ou fichier | Rôle |
| --- | --- |
| `www/index.html` | le jeu complet, sans internet |
| `www/confidentialite.html` | la page de confidentialité, en français et en anglais |
| `Sources/` | le code de l'appli (Swift) |
| `Ressources/` | l'icône, la couleur de fond, la déclaration de confidentialité d'Apple |
| `docs/` | le jeu à installer depuis Safari, sans App Store (GitHub Pages) |
| `project.yml` | la recette du projet Xcode |
| `codemagic.yaml` | la construction sur un Mac dans le cloud (Codemagic) |
| `.github/workflows/essai.yml` | la même vérification, avec GitHub |

## Construire sans Mac

1. Mettre ce dossier dans un dépôt GitHub public (c'est gratuit, et le dossier `docs` peut alors être mis en ligne).
2. Vérifier d'abord, sans payer : dans GitHub, onglet « Actions », « Essai iPhone », « Run workflow ».
   L'appli est construite, lancée sur un iPhone simulé, et deux captures sont enregistrées.
   Dans Codemagic, le même essai s'appelle « 1 Essai sans compte Apple ».
3. Une fois le compte Apple Developer ouvert, lancer dans Codemagic « 2 Envoi vers App Store Connect ».

## L'installer tout de suite, sans App Store

Dans GitHub : « Settings », « Pages », « Deploy from a branch », branche `main`, dossier `/docs`, « Save ».
Une minute plus tard, ouvrir l'adresse affichée dans Safari, toucher Partager, puis « Sur l'écran d'accueil ».
Le jeu s'ouvre en plein écran avec son icône et marche sans internet après la première ouverture.

## Avant l'envoi vers App Store Connect

Sur developer.apple.com, avec le compte de l'adulte responsable :

- créer l'identifiant `ch.valblanc.pisteblanche` et cocher « Game Center » et « In-App Purchase » ;
- dans App Store Connect, créer l'appli, les trois classements et l'achat avec les identifiants de
  `fiche app store.txt` ;
- créer une clé « App Store Connect API » avec le rôle « App Manager », et l'ajouter dans Codemagic
  sous le nom `cle-piste-blanche` ;
- dans Codemagic, créer le certificat « Apple Distribution », puis récupérer le profil « App Store ».

## À savoir

- Premier essai réussi le 1er janvier 2027 : construit avec Xcode 26.6, lancé sur un iPhone 17 Pro simulé.
- L'identifiant `ch.valblanc.pisteblanche` peut être changé, mais seulement avant la première mise en
  vente, et partout à la fois (`project.yml`, `codemagic.yaml`, `outils/essai.sh`).
- Il n'y a pas de pub dans cette version. Le jeu est déjà prévu pour en recevoir plus tard
  (`PBA.ads` dans le code du jeu), avec le retrait des pubs compris dans le Pack Premium.
- Ne jamais mettre de mot de passe ni de clé dans ce dossier.
