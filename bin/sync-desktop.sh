#!/usr/bin/env bash
set -uo pipefail

# Valori predefiniti, sovrascrivibili dal file di configurazione
REMOTE_DIR="gdrive:Scrivania"
MAX_DELETE=25
NOTIFY=1
NOTIFY_INTERVAL=3600

CONFIG_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/rclone-desktop-sync/config"
if [ -f "$CONFIG_FILE" ]; then
    # shellcheck source=/dev/null
    . "$CONFIG_FILE"
fi

# Rileva la cartella Scrivania/Desktop (locale IT/EN)
if command -v xdg-user-dir >/dev/null 2>&1; then
    LOCAL_DIR="$(xdg-user-dir DESKTOP)"
elif [ -d "$HOME/Scrivania" ]; then
    LOCAL_DIR="$HOME/Scrivania"
else
    LOCAL_DIR="$HOME/Desktop"
fi

LOG_FILE="$HOME/.rclone_sync.log"
FILTER_FILE="$HOME/.rclone-filters"
RUN_LOCK="${XDG_RUNTIME_DIR:-/tmp}/sync-desktop.lock"
STATE_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/rclone-desktop-sync.lastnotify"

log() { echo "$(date '+%Y/%m/%d %H:%M:%S') $*" >> "$LOG_FILE"; }

notify_error() {
    [ "$NOTIFY" = "1" ] || return 0
    command -v notify-send >/dev/null 2>&1 || return 0
    local now last
    now="$(date +%s)"
    last="$(cat "$STATE_FILE" 2>/dev/null || echo 0)"
    if [ $((now - last)) -ge "$NOTIFY_INTERVAL" ]; then
        notify-send -u critical "rclone-desktop-sync" "$1" || true
        mkdir -p "$(dirname "$STATE_FILE")"
        echo "$now" > "$STATE_FILE"
    fi
}

# 1. Esce in silenzio se un'altra istanza è in esecuzione
exec 9>"$RUN_LOCK"
flock -n 9 || exit 0

# 2. Esce in silenzio se il computer è offline (solo risoluzione DNS)
getent hosts www.googleapis.com >/dev/null 2>&1 || exit 0

# 3. Verifica cartella locale e file filtri
if [ ! -d "$LOCAL_DIR" ]; then
    log "ERROR : cartella locale $LOCAL_DIR non trovata."
    notify_error "Cartella locale non trovata: $LOCAL_DIR"
    exit 1
fi
[ -f "$FILTER_FILE" ] || echo "+ **" > "$FILTER_FILE"

# 4. Sincronizzazione bidirezionale con limiti di sicurezza
rclone bisync "$LOCAL_DIR" "$REMOTE_DIR" \
    --filters-file "$FILTER_FILE" \
    --tpslimit 8 \
    --max-delete "$MAX_DELETE" \
    --log-file="$LOG_FILE" \
    --log-level INFO
rc=$?

if [ "$rc" -ne 0 ]; then
    log "ERROR : rclone bisync terminato con codice $rc (vedi README: ripristino con --resync)."
    notify_error "Sincronizzazione fallita (codice $rc). Controlla ~/.rclone_sync.log"
else
    rm -f "$STATE_FILE"
fi
exit "$rc"
