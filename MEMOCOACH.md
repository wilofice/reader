# MemoCoach (terminal) — mémoriser un texte par masquage progressif

Outil indépendant à utiliser à côté de [repetiteur](file:///Users/galahassa/dvs/reader/repetiteur), inspiré des méthodes de mémorisation progressive de MemoCoach.

Le principe : le texte est affiché **phrase par phrase** (une phrase par ligne au maximum), puis vous masquez progressivement **un mot de plus par phrase** jusqu’à pouvoir réciter tout le texte de mémoire.

## Démarrer (choisissez une seule source)

```sh
# 1. Avec le texte déjà copié dans votre presse-papiers (le plus rapide)
memocoach --clipboard

# 2. Avec un fichier texte
memocoach mon-script.txt

# 3. Avec le texte d’exemple fourni (pour tester tout de suite)
memocoach --example

# 4. En collant le texte directement dans le terminal (puis Entrée et Ctrl-D)
memocoach --paste
```

## Exemples avec options (facultatif)

```sh
# Démarrer directement avec la méthode « premières lettres » (B______)
memocoach mon-script.txt -m initiales

# Cacher 2 mots par phrase à chaque appui (-w 2)
memocoach mon-script.txt -w 2

# Ne cacher que les verbes
memocoach mon-script.txt -m verbes

# Aperçu dans le terminal sans ouvrir l’interface (affiche le palier 3)
memocoach --example --list --level 3
```

## Méthodes disponibles

| Touche | Méthode | Principe |
| --- | --- | --- |
| `1` | `fin` (défaut) | Cache le dernier mot visible de chaque phrase |
| `2` | `debut` | Cache le premier mot visible de chaque phrase |
| `3` | `aleatoire` | Cache un mot au hasard par phrase (ordre réversible) |
| `4` | `initiales` | Ne garde que la première lettre des mots cachés (`B______`) |
| `5` | `lignes` | Cache une phrase entière de plus à chaque palier |
| `6` | `verbes` | Ne cache que les verbes, phrase par phrase |

## Commandes clavier

| Touche | Action |
| --- | --- |
| `+`, `=`, `→`, Entrée, Espace | Cacher un mot supplémentaire par paragraphe (augmenter la difficulté) |
| `-`, `←`, Retour arrière | Révéler un mot par paragraphe (baisser la difficulté) |
| `v` ou Tab | Aperçu éclair : réaffiche tout le texte, puis remasque à la touche suivante |
| `i` | Activer/désactiver les initiales sur les mots cachés |
| `m` (ou `1`–`6`) | Changer de méthode de mémorisation |
| `s` | Basculer entre découpage phrase par phrase et lignes brutes |
| `0` ou `r` | Tout réinitialiser (palier 0, texte complet visible) |
| `*` ou `c` | Tout cacher d’un coup |
| `↑` / `↓`, Page préc. / suiv. | Faire défiler un texte long |
| `q` ou Échap | Quitter |

## Usage avec `repetiteur`

1. Ouvrez un premier terminal (ou panneau tmux) avec `repetiteur` pour écouter le guidage dans votre écouteur.
2. Ouvrez un second terminal à côté avec `memocoach -c` sur le même script pour vous tester visuellement par masquage progressif.
