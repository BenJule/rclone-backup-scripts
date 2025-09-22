# 🚀 Master Backup System

Ein vereinfachtes All-in-One Backup & Recovery System für Linux Server mit Docker und rclone Google Drive Integration.

## 📋 Überblick

Dieses System ersetzt mehrere komplexe Backup-Skripte durch zwei einfache Master-Skripte:
- **Ein Backup-Skript** für alle Backup-Modi
- **Ein Recovery-Skript** mit interaktivem Menü

## ✨ Features

- 🗂️ **System-Backup**: Home-Verzeichnis, /etc, /opt, /var/log
- 🐳 **Docker-Backup**: Alle Volumes, Container-Configs, Compose-Files, Images
- ⚙️ **Portainer-Backup**: Komplettes Portainer Volume + Container-Info
- ☁️ **Google Drive Integration**: Automatischer Upload mit rclone
- 🔄 **Flexible Modi**: Full, Incremental, Docker-only, Portainer, System-only
- 📅 **Automatisierung**: Cron-Jobs für regelmäßige Backups
- 🎯 **Recovery-System**: Interaktive Wiederherstellung mit Menü

## 🛠️ Installation

### 1. Voraussetzungen
```bash
# rclone installieren
sudo apt update && sudo apt install rclone

# Google Drive konfigurieren
rclone config
```

### 2. Skripte installieren
```bash
# Repository klonen
git clone https://github.com/YOUR-USERNAME/master-backup-system.git
cd master-backup-system

# Skripte ausführbar machen
chmod +x master-backup.sh master-recovery.sh

# Log-Verzeichnis erstellen
mkdir -p ~/logs
```

### 3. Konfiguration anpassen
Bearbeite in beiden Skripten:
```bash
REMOTE_NAME="Google Drive"              # Dein rclone Remote Name
BACKUP_BASE_DIR="Backup/Server/$(hostname)"  # Dein gewünschter Pfad
```

## 🚀 Verwendung

### Backup-Modi

```bash
# Vollständiges Backup (System + Docker + Portainer)
./master-backup.sh full

# Nur wichtige tägliche Dateien
./master-backup.sh incremental

# Nur Docker Container und Volumes
./master-backup.sh docker-only

# Nur Portainer
./master-backup.sh portainer

# Nur System-Dateien
./master-backup.sh system-only
```

### Recovery-System

```bash
# Interaktives Menü starten
./master-recovery.sh
```

**Recovery-Optionen:**
- 🗂️ System-Dateien wiederherstellen
- 🐳 Docker Volumes wiederherstellen
- 🐳 Docker Container Images wiederherstellen
- 📄 Docker Compose Files wiederherstellen
- ⚙️ Portainer komplett wiederherstellen
- 📋 Verfügbare Backups anzeigen
- 🔍 Backup-Inhalt durchsuchen
- 💾 Vollständige Systemwiederherstellung

### Automatisierung

Füge zu deiner crontab hinzu:
```bash
crontab -e

# Vollständiges Backup jeden Sonntag um 1:00 Uhr
0 1 * * 0 /path/to/master-backup.sh full

# Tägliches inkrementelles Backup um 23:00 Uhr
0 23 * * * /path/to/master-backup.sh incremental

# Docker-only Backup täglich um 22:00 Uhr
0 22 * * * /path/to/master-backup.sh docker-only
```

## 📊 Google Drive Struktur

```
Google Drive: Backup/Server/HOSTNAME/
├── system/
│   ├── home/           # /home/user Dateien
│   ├── etc/            # System-Konfiguration
│   ├── opt/            # Installierte Software
│   └── log/            # System-Logs
├── docker/
│   └── YYYY-MM-DD_HH-MM-SS/
│       ├── volumes/    # Docker Volume Backups (.tar.gz)
│       ├── containers/ # Container-Configs (inspect.json, logs.txt)
│       ├── compose/    # Docker Compose Files
│       ├── images/     # Container Images (.tar.gz)
│       └── configs/    # System-Infos (networks, etc.)
├── portainer/
│   └── YYYY-MM-DD_HH-MM-SS/
│       ├── portainer-data-DATE.tar.gz
│       ├── portainer-container-info-DATE.json
│       └── portainer-processes-DATE.txt
└── incremental/
    ├── Documents/
    ├── Desktop/
    ├── Pictures/
    ├── config/
    └── etc/
```

## 📋 Backup-Inhalte

### Vollständiges Backup (`full`):
- **System**: `/home/user`, `/etc`, `/opt`, `/var/log`
- **Docker**: Alle Volumes, Container-Configs, Compose-Files, wichtige Images
- **Portainer**: Komplettes Volume + Container-Info

### Inkrementelles Backup (`incremental`):
- **Wichtige Dateien**: Bilder, bin, .config, /etc
- **Nur geänderte Dateien** werden übertragen

### Docker-only Backup (`docker-only`):
- **Alle Docker Volumes** (benannte Volumes)
- **Container-Informationen** (inspect, logs)
- **Compose-Files** und .env Files
- **Wichtige Container** als exportierte Images

### Portainer Backup (`portainer`):
- **Portainer Volume** komplett
- **Container-Konfiguration**

## 🔧 Monitoring

### Log-Dateien prüfen:
```bash
# Master Backup Logs
tail -f ~/logs/master-backup.log

# Master Recovery Logs
tail -f ~/logs/master-recovery.log

# Backup-Status prüfen
grep "erfolgreich\|Fehler" ~/logs/master-backup.log | tail -10
```

### Backup-Status prüfen:
```bash
# Google Drive Inhalt anzeigen
rclone lsd "Google Drive:Backup/Server/"

# Aktuelle Backups anzeigen
rclone lsd "Google Drive:Backup/Server/HOSTNAME/docker/"
rclone lsd "Google Drive:Backup/Server/HOSTNAME/portainer/"

# Speicherplatz prüfen
rclone about "Google Drive:"
```

## 🚨 Notfall-Wiederherstellung

### Schnelle Portainer-Wiederherstellung:
```bash
./master-recovery.sh
# -> Option 5: Portainer komplett wiederherstellen
```

### Komplette Systemwiederherstellung:
```bash
./master-recovery.sh
# -> Option 8: Vollständige Systemwiederherstellung
# ⚠️ WARNUNG: Überschreibt alles!
```

## 📏 Typische Backup-Größen & Zeiten

**Backup-Größen:**
- System-Backup: ~500MB - 2GB
- Docker Volumes: ~100MB - 1GB
- Portainer: ~300KB - 1MB
- Vollständiges Backup: ~1-5GB

**Geschätzte Zeiten:**
- Vollständiges Backup: 30-60 Minuten
- Inkrementelles Backup: 5-15 Minuten
- Docker-only Backup: 15-30 Minuten
- Portainer Backup: 1-2 Minuten

## 🎯 Vorteile

- **Vereinfacht**: Ein Backup-Skript statt 5+ separater Skripte
- **Flexibel**: Verschiedene Modi je nach Bedarf
- **Interaktiv**: Recovery mit benutzerfreundlichem Menü
- **Automatisiert**: Cron-Jobs für regelmäßige Backups
- **Umfassend**: System, Docker, Portainer - alles abgedeckt
- **Sicher**: Automatische Bereinigung alter Backups

## 📝 Lizenz

MIT License - Siehe [LICENSE](LICENSE) Datei

## 🤝 Beitragen

Pull Requests und Issues sind willkommen!

## ⚠️ Haftungsausschluss

Diese Skripte werden "wie sie sind" zur Verfügung gestellt. Teste sie gründlich in einer sicheren Umgebung bevor du sie produktiv einsetzt. Backup-Strategien sollten immer getestet und validiert werden.