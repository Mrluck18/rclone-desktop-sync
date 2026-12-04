#!/usr/bin/env bash
set -uo pipefail

REMOTE_DIR="gdrive:Scrivania"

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

log() { echo "$(date '+%Y/%m/%d %H:%M:%S') $*" >> "$LOG_FILE"; }

# 1. Esce in silenzio se un'altra istanza è in esecuzione
exec 9>"$RUN_LOCK"
flock -n 9 || exit 0

# 2. Esce in silenzio se il computer è offline (solo risoluzione DNS)
getent hosts www.googleapis.com >/dev/null 2>&1 || exit 0

# 3. Verifica cartella locale e file filtri
if [ ! -d "$LOCAL_DIR" ]; then
    log "ERROR : cartella locale $LOCAL_DIR non trovata."
    exit 1
fi
[ -f "$FILTER_FILE" ] || echo "+ **" > "$FILTER_FILE"

# 4. Sincronizzazione bidirezionale
rclone bisync "$LOCAL_DIR" "$REMOTE_DIR" \
    --filters-file "$FILTER_FILE" \
    --tpslimit 8 \
    --log-file="$LOG_FILE" \
    --log-level INFO
rc=$?

if [ "$rc" -ne 0 ]; then
    log "ERROR : rclone bisync terminato con codice $rc (vedi README: ripristino con --resync)."
fi
exit "$rc"
