#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$HOME/.local/bin"
SYSTEMD_USER_DIR="$HOME/.config/systemd/user"
FILTER_FILE="$HOME/.rclone-filters"
MIN_RCLONE="1.58.0"

install_dependencies() {
    if command -v rclone >/dev/null 2>&1 && command -v xdg-user-dir >/dev/null 2>&1; then
        echo "[OK] Dipendenze (rclone, xdg-user-dirs) già installate."
        return
    fi

    echo "[INFO] Installazione dipendenze di sistema..."
    if command -v apt-get >/dev/null 2>&1; then
        sudo apt-get update && sudo apt-get install -y rclone xdg-user-dirs
    elif command -v dnf >/dev/null 2>&1; then
        sudo dnf install -y rclone xdg-user-dirs
    elif command -v pacman >/dev/null 2>&1; then
        sudo pacman -S --needed --noconfirm rclone xdg-user-dirs
    else
        echo "[ERRORE] Gestore pacchetti non supportato. Installa manualmente 'rclone' e 'xdg-user-dirs'."
        exit 1
    fi
}

check_rclone_version() {
    local ver
    ver="$(rclone version | head -n1 | sed 's/^rclone v//')"
    if [ "$(printf '%s\n%s\n' "$MIN_RCLONE" "$ver" | sort -V | head -n1)" != "$MIN_RCLONE" ]; then
        echo "[ERRORE] rclone $ver è troppo vecchio: serve almeno $MIN_RCLONE (supporto a bisync)."
        echo "         Installa una versione recente da https://rclone.org/install/"
        exit 1
    fi
    echo "[OK] rclone $ver"
}

install_dependencies
check_rclone_version

mkdir -p "$BIN_DIR" "$SYSTEMD_USER_DIR"

install -m 755 "$REPO_DIR/bin/sync-desktop.sh" "$BIN_DIR/sync-desktop.sh"
install -m 644 "$REPO_DIR/systemd/sync-desktop.service" "$SYSTEMD_USER_DIR/sync-desktop.service"
install -m 644 "$REPO_DIR/systemd/sync-desktop.timer" "$SYSTEMD_USER_DIR/sync-desktop.timer"

if [ ! -f "$FILTER_FILE" ]; then
    install -m 644 "$REPO_DIR/config/rclone-filters.example" "$FILTER_FILE"
    echo "[OK] Creato file filtri predefinito in $FILTER_FILE"
else
    echo "[OK] File filtri esistente preservato in $FILTER_FILE"
fi

CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/rclone-desktop-sync"
mkdir -p "$CONFIG_DIR"
if [ ! -f "$CONFIG_DIR/config" ]; then
    install -m 644 "$REPO_DIR/config/sync-desktop.conf.example" "$CONFIG_DIR/config"
    echo "[OK] Creato file di configurazione in $CONFIG_DIR/config"
else
    echo "[OK] Configurazione esistente preservata in $CONFIG_DIR/config"
fi

systemctl --user daemon-reload
systemctl --user enable --now sync-desktop.timer

echo ""
echo "Installazione completata. Prossimi passi:"
echo "  1. Configura il remote 'gdrive' con 'rclone config' (o copia ~/.config/rclone/rclone.conf)."
echo "  2. Primo allineamento manuale:"
echo "     rclone bisync \"\$(xdg-user-dir DESKTOP)\" gdrive:Scrivania --filters-file ~/.rclone-filters --resync --tpslimit 8 --verbose"
