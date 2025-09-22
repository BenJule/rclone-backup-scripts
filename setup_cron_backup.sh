#!/bin/bash

# Script zum Einrichten des automatischen Backups via Cron

echo "Richte automatisches Google Drive Backup ein..."

# Füge Cron Job hinzu (täglich um 2:00 Uhr)
(crontab -l 2>/dev/null; echo "0 2 * * * /home/benlue/gdrive_backup.sh") | crontab -

echo "Cron Job hinzugefügt: Backup läuft täglich um 2:00 Uhr"
echo "Aktuelle Cron Jobs:"
crontab -l

echo ""
echo "Zum manuellen Starten des Backups:"
echo "./gdrive_backup.sh"

echo ""
echo "Zum Anzeigen der Backup-Logs:"
echo "tail -f /home/benlue/gdrive_backup.log"