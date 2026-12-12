#!/bin/bash
# Installe rep, mc et mcv dans ~/.local/bin et prépare spaCy (fr_core_news_md) pour les verbes.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
BIN_DIR="$HOME/.local/bin"

chmod +x "$ROOT_DIR/rep" "$ROOT_DIR/mc" "$ROOT_DIR/mcv"
mkdir -p "$BIN_DIR"

rm -f "$BIN_DIR/repetiteur" "$BIN_DIR/memocoach" "$BIN_DIR/memocoach-voix"
ln -sf "$ROOT_DIR/rep" "$BIN_DIR/rep"
ln -sf "$ROOT_DIR/mc" "$BIN_DIR/mc"
ln -sf "$ROOT_DIR/mcv" "$BIN_DIR/mcv"

printf 'Commandes installées dans %s : rep, mc, mcv\n' "$BIN_DIR"

case ":$PATH:" in
    *":$BIN_DIR:"*) ;;
    *)
        printf '\nAjoutez ~/.local/bin à votre PATH (~/.zshrc) :\n'
        printf '  export PATH="$HOME/.local/bin:$PATH"\n'
        ;;
esac

coach_python=""
for candidate in python3.12 python3.13 python3.11 python3.10 python3; do
    if command -v "$candidate" >/dev/null 2>&1 && "$candidate" -c 'import sys; sys.exit(0 if (3,10) <= sys.version_info[:2] <= (3,13) else 1)' >/dev/null 2>&1; then
        coach_python="$(command -v "$candidate")"
        break
    fi
done

if [ -n "$coach_python" ]; then
    if [ ! -x "$ROOT_DIR/.venv-coach/bin/python" ]; then
        printf 'Création de .venv-coach (%s)…\n' "$coach_python"
        "$coach_python" -m venv "$ROOT_DIR/.venv-coach"
    fi
    venv_py="$ROOT_DIR/.venv-coach/bin/python"
    if ! "$venv_py" -c 'import spacy; spacy.load("fr_core_news_md")' >/dev/null 2>&1; then
        printf 'Installation de spaCy et du modèle français fr_core_news_md…\n'
        "$venv_py" -m pip install --quiet -r "$ROOT_DIR/requirements-coach.txt"
        "$venv_py" -m spacy download fr_core_news_md
    fi
    printf 'OK  Détection des verbes spaCy (fr_core_news_md) prête.\n'
else
    printf 'Info : Python 3.10-3.13 absent ; mc/mcv utiliseront le repli heuristique pour les verbes.\n'
fi

if ! command -v ollama >/dev/null 2>&1 && [ ! -x /Applications/Ollama.app/Contents/Resources/ollama ]; then
    printf '\nPour la voix (rep et mcv), installez les modèles :\n'
    printf '  %s/install.sh --models\n' "$ROOT_DIR"
fi
