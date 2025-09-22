# Changelog

Alle wichtigen Änderungen an diesem Projekt werden in dieser Datei dokumentiert.

## [1.0.0] - 2025-09-22

### Hinzugefügt
- Initialer Release des Master Backup Systems
- `master-backup.sh` - Vereinheitlichtes Backup-Skript mit verschiedenen Modi
- `master-recovery.sh` - Interaktives Recovery-System
- Unterstützung für System-, Docker- und Portainer-Backups
- Google Drive Integration via rclone
- Automatische Bereinigung alter Backups
- Umfassende Dokumentation
- Cron-Integration für automatisierte Backups

### Features
- **5 Backup-Modi**: full, incremental, docker-only, portainer, system-only
- **8 Recovery-Optionen**: Verschiedene Wiederherstellungsoptionen mit interaktivem Menü
- **Docker-Support**: Backup aller Volumes, Container-Configs, Compose-Files und Images
- **Portainer-Integration**: Komplettes Portainer Volume Backup
- **Flexible Konfiguration**: Anpassbare Backup-Ziele und Ausschlüsse
- **Logging**: Detaillierte Logs für alle Backup- und Recovery-Operationen

### Technische Details
- Bash-basierte Skripte für maximale Kompatibilität
- rclone für Cloud-Storage Integration
- Docker für Volume-Backups
- Automatische Fehlerbehandlung und Validierung
- Sichere Temporary File Behandlung