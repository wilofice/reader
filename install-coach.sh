#!/bin/bash
# Installe repetiteur, mc et mcv dans ~/.local/bin sur macOS/Linux.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
BIN_DIR="$HOME/.local/bin"

chmod +x "$ROOT_DIR/repetiteur" "$ROOT_DIR/mc" "$ROOT_DIR/mcv"
mkdir -p "$BIN_DIR"

ln -sf "$ROOT_DIR/repetiteur" "$BIN_DIR/repetiteur"
ln -sf "$ROOT_DIR/mc" "$BIN_DIR/mc"
ln -sf "$ROOT_DIR/mcv" "$BIN_DIR/mcv"

printf 'Commandes installées dans %s : repetiteur, mc, mcv\n' "$BIN_DIR"

case ":$PATH:" in
    *":$BIN_DIR:"*) ;;
    *)
        printf '\nAjoutez ~/.local/bin à votre PATH (~/.zshrc) :\n'
        printf '  export PATH="$HOME/.local/bin:$PATH"\n'
        ;;
esac

if ! command -v ollama >/dev/null 2>&1 && [ ! -x /Applications/Ollama.app/Contents/Resources/ollama ]; then
    printf '\nPour la voix (repetiteur et mcv), installez les modèles :\n'
    printf '  %s/install.sh --models\n' "$ROOT_DIR"
fi
