#!/usr/bin/env bash
set -euo pipefail

# Aurora v2.0 installer / uninstaller.
# Adds a single `source` line to ~/.bashrc (with a backup) — never copies prompt code into ~/.bashrc.
#
# Usage:
#   bash install.sh [install] [--bin] [--symbols-font]
#   bash install.sh uninstall

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASHRC="${HOME}/.bashrc"
LOCAL_BIN="${HOME}/.local/bin"
FONTS_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"
START_TAG="# >>> aurora-prompt >>>"
END_TAG="# <<< aurora-prompt <<<"
SOURCE_LINE="source \"${REPO_DIR}/aurora.sh\""

install_bin() {
    mkdir -p "$LOCAL_BIN"
    chmod +x "${REPO_DIR}/bin/aurora" 2>/dev/null || true
    ln -sf "${REPO_DIR}/bin/aurora" "${LOCAL_BIN}/aurora"
    echo "Linked CLI: ${LOCAL_BIN}/aurora -> ${REPO_DIR}/bin/aurora"
}

install_symbols_font() {
    local url="https://github.com/ryanoasis/nerd-fonts/raw/HEAD/patched-fonts/NerdFontsSymbolsOnly/SymbolsNerdFontMono-Regular.ttf"
    mkdir -p "$FONTS_DIR"
    local dest="${FONTS_DIR}/SymbolsNerdFontMono-Regular.ttf"
    if command -v curl &>/dev/null; then
        curl -fsSL "$url" -o "$dest"
    elif command -v wget &>/dev/null; then
        wget -qO "$dest" "$url"
    else
        echo "Error: curl or wget required to download SymbolsNerdFontMono." >&2
        return 1
    fi
    if command -v fc-cache &>/dev/null; then
        fc-cache -f "$FONTS_DIR" >/dev/null 2>&1 || true
    fi
    echo "Installed fallback symbols font: $dest"
    echo "Restart your terminal to enable rounded bubbles / powerline caps."
}

uninstall() {
    if [[ -f "$BASHRC" ]] && grep -qF "$START_TAG" "$BASHRC"; then
        cp "$BASHRC" "${BASHRC}.aurora.bak"
        local tmp
        tmp="$(mktemp)"
        awk -v s="$START_TAG" -v e="$END_TAG" '
            $0 == s { skip=1; next }
            $0 == e { skip=0; next }
            !skip { print }
        ' "$BASHRC" > "$tmp"
        mv "$tmp" "$BASHRC"
        echo "Removed Aurora from $BASHRC (backup saved at ${BASHRC}.aurora.bak)."
    else
        echo "Aurora block not found in $BASHRC."
    fi
    if [[ -L "${LOCAL_BIN}/aurora" ]]; then
        rm -f "${LOCAL_BIN}/aurora"
        echo "Removed ${LOCAL_BIN}/aurora symlink."
    fi
}

install() {
    local with_bin=false with_font=false arg
    for arg in "$@"; do
        case "$arg" in
            --bin)          with_bin=true ;;
            --symbols-font) with_font=true ;;
            *) echo "Unknown option: $arg" >&2; exit 1 ;;
        esac
    done

    touch "$BASHRC"
    if grep -qF "$START_TAG" "$BASHRC"; then
        uninstall >/dev/null
    else
        cp "$BASHRC" "${BASHRC}.aurora.bak"
    fi
    {
        printf '\n%s\n' "$START_TAG"
        printf '[ -r "%s/aurora.sh" ] && %s\n' "$REPO_DIR" "$SOURCE_LINE"
        printf '%s\n' "$END_TAG"
    } >> "$BASHRC"
    echo "Installed Aurora into $BASHRC (1-line source block)."
    echo "Backup saved at ${BASHRC}.aurora.bak"

    [[ "$with_bin" == true ]]  && install_bin
    [[ "$with_font" == true ]] && install_symbols_font

    echo ""
    echo "Reload your shell and run:"
    echo "  source ~/.bashrc"
    echo "  aurora doctor"
    echo "  aurora config"
}

case "${1:-install}" in
    install)
        shift || true
        install "$@"
        ;;
    --bin|--symbols-font)
        install "$@"
        ;;
    uninstall)
        uninstall
        ;;
    *)
        echo "Usage: $0 [install [--bin] [--symbols-font] | uninstall]" >&2
        exit 1
        ;;
esac
