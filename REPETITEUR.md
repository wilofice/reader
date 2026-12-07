# Répétiteur — préparer une vidéo face caméra

Outil indépendant de Reader, utilisant le même moteur vocal Ollama/Phonon.
Le script est découpé par défaut en passages de **13 mots maximum**, sans dépasser
une phrase. Pour les phrases longues, une virgule, un point-virgule, deux-points
ou une ponctuation finale située près de la limite est privilégiée. Sans pause
adaptée, le passage coupe entre deux mots. Les paragraphes restent des limites.
Une abréviation ou un point dans une citation peut nécessiter
de réorganiser le texte en paragraphes courts : le découpage est heuristique.

```sh
repetiteur --clipboard
repetiteur mon-script.txt
repetiteur --paste
repetiteur mon-script.txt -s 3
repetiteur mon-script.txt -w 11
repetiteur mon-script.txt --list
```

Sans argument, collez le script, puis Entrée et Ctrl-D sur une ligne vide.
Le premier passage est lu automatiquement. Ensuite, prenez votre temps pour
le dire face caméra : aucun passage ne défile automatiquement.

| Touche | Action |
| --- | --- |
| Flèche haut, flèche bas, Espace ou `r` | Rejouer le passage depuis le début |
| Flèche droite, `n` ou Entrée | Passage suivant et lecture |
| Flèche gauche ou `b` | Passage précédent et lecture |
| `p` | Arrêter l’audio en cours |
| `v` | Masquer ou revoir le texte |
| `-` / `+` (ou `=`) | Réduire / augmenter la limite d’un mot, de 3 à 80 |
| `q` | Quitter |

Le changement de taille redécoupe le script et rejoue le passage contenant le
début du passage précédent : quelques mots peuvent être répétés, aucun n’est
sauté. La nouvelle limite est visible en haut. Le cache audio est renouvelé
lors de ce changement. `-s` regroupe des phrases mais conserve la limite `-w`.

Ollama doit être démarré ; `phonon:40m-fr` est utilisé par défaut. Le modèle
absent est téléchargé par le moteur existant lors du premier appel. Pour
l’anglais : `--model phonon:31m-en`. `--url` permet de choisir le serveur.
Sur macOS, la lecture utilise `afplay` ; ailleurs, FFplay est nécessaire.
Les mêmes dépendances que la voix Reader suffisent (`./install.sh --models`).

Un exemple court est disponible :

```sh
repetiteur /Users/galahassa/dvs/reader/EXEMPLE-REPETITEUR.txt
```

Le cache audio est temporaire et supprimé à la fermeture. Le prototype reprend
au premier passage à chaque lancement et ne mesure pas votre mémorisation.
Il attend une action clavier après chaque écoute ; utilisez un écouteur pour
éviter que la voix de guidage soit captée par la caméra.

Pour installer la commande sur un autre Mac, depuis ce dépôt :

```sh
chmod +x repetiteur
mkdir -p "$HOME/.local/bin"
ln -s "$PWD/repetiteur" "$HOME/.local/bin/repetiteur"
```
