#!/bin/bash

# Google Drive Backup Script mit rclone
# Erstellt am: $(date +"%Y-%m-%d")

LOG_FILE="/home/benlue/gdrive_backup.log"
BACKUP_SOURCE="/home/benlue"
BACKUP_DEST="gdrive:Backup/Client"
EXCLUDE_FILE="/home/benlue/.rclone_exclude"

log_message() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

log_message "=== Google Drive Backup gestartet ==="

# Erstelle Exclude-Datei falls sie nicht existiert
if [ ! -f "$EXCLUDE_FILE" ]; then
    cat > "$EXCLUDE_FILE" << EOF
.cache/
.local/share/Trash/
.thumbnails/
*.tmp
*.temp
.git/
node_modules/
__pycache__/
*.pyc
.DS_Store
Thumbs.db
EOF
    log_message "Exclude-Datei erstellt: $EXCLUDE_FILE"
fi

# Backup ausführen
log_message "Synchronisiere $BACKUP_SOURCE nach $BACKUP_DEST"

rclone sync "$BACKUP_SOURCE" "$BACKUP_DEST" \
    --exclude-from="$EXCLUDE_FILE" \
    --progress \
    --transfers 4 \
    --checkers 8 \
    --stats 30s \
    --stats-log-level NOTICE \
    --log-file="$LOG_FILE" \
    --log-level INFO

SYNC_EXIT_CODE=$?

if [ $SYNC_EXIT_CODE -eq 0 ]; then
    log_message "=== Backup erfolgreich abgeschlossen ==="
else
    log_message "=== Backup mit Fehlern beendet (Exit Code: $SYNC_EXIT_CODE) ==="
fi

# Cleanup: Lösche Dateien älter als 30 Tage aus dem Google Drive Backup
log_message "Cleanup: Lösche alte Dateien (älter als 30 Tage)"
rclone delete "$BACKUP_DEST" --min-age 30d --log-file="$LOG_FILE" --log-level INFO

log_message "=== Backup-Prozess beendet ==="
exit $SYNC_EXIT_CODE