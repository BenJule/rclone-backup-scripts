# RClone Google Drive Backup Scripts

Automatische Backup-Scripts für Google Drive mit rclone.

## Dateien

- `gdrive_backup.sh` - Hauptbackup-Script
- `setup_cron_backup.sh` - Script zum Einrichten automatischer Backups
- `.rclone_exclude` - Ausschlussliste für Dateien/Ordner

## Installation

1. **RClone konfigurieren:**
   ```bash
   rclone config create gdrive drive
   ```

2. **Scripts ausführbar machen:**
   ```bash
   chmod +x gdrive_backup.sh setup_cron_backup.sh
   ```

3. **Automatisches Backup einrichten:**
   ```bash
   ./setup_cron_backup.sh
   ```

## Verwendung

### Manuelles Backup
```bash
./gdrive_backup.sh
```

### Logs anzeigen
```bash
tail -f /home/$USER/gdrive_backup.log
```

## Konfiguration

Das Script sichert standardmäßig:
- Quelle: `/home/$USER`
- Ziel: `gdrive:Backup/Client`
- Ausschlüsse: Siehe `.rclone_exclude`

## Features

- Inkrementelle Synchronisation
- Detailliertes Logging
- Automatische Bereinigung (30 Tage)
- Exclude-Filter für temporäre Dateien
- Progress-Anzeige

## Anpassung

Bearbeite die Variablen am Anfang von `gdrive_backup.sh`:
- `BACKUP_SOURCE` - Quellverzeichnis
- `BACKUP_DEST` - Zielverzeichnis in Google Drive
- `EXCLUDE_FILE` - Pfad zur Ausschlussliste