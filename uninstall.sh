#!/usr/bin/env bash
set -euo pipefail

systemctl --user disable --now sync-desktop.timer 2>/dev/null || true

rm -f "$HOME/.local/bin/sync-desktop.sh" \
      "$HOME/.config/systemd/user/sync-desktop.service" \
      "$HOME/.config/systemd/user/sync-desktop.timer"

systemctl --user daemon-reload

echo "Disinstallazione completata."
echo "File filtri e log mantenuti: ~/.rclone-filters, ~/.rclone_sync.log"
