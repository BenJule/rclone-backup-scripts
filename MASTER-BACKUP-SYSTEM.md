# 🚀 MASTER BACKUP SYSTEM

Vereinfachtes All-in-One Backup & Recovery System für Server mit Docker

## 📁 Die beiden Master-Skripte

### 💾 **master-backup.sh** - Ein Skript für alle Backups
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

### 🔄 **master-recovery.sh** - Interaktive Wiederherstellung
```bash
# Interaktives Menü starten
./master-recovery.sh
```

**Recovery-Optionen:**
- 🗂️  System-Dateien wiederherstellen
- 🐳 Docker Volumes wiederherstellen
- 🐳 Docker Container Images wiederherstellen
- 📄 Docker Compose Files wiederherstellen
- ⚙️  Portainer komplett wiederherstellen
- 📋 Verfügbare Backups anzeigen
- 🔍 Backup-Inhalt durchsuchen
- 💾 Vollständige Systemwiederherstellung

## ⏰ Automatisierung (Cron)

```
# Vollständiges Backup jeden Sonntag um 1:00 Uhr
0 1 * * 0 /home/benlue/master-backup.sh full

# Tägliches inkrementelles Backup um 23:00 Uhr
0 23 * * * /home/benlue/master-backup.sh incremental

# Docker-only Backup täglich um 22:00 Uhr
0 22 * * * /home/benlue/master-backup.sh docker-only
```

## 📂 Was wird gesichert

### Vollständiges Backup (`full`):
- **System**: `/home/benlue`, `/etc`, `/opt`, `/var/log`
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

## 📊 Google Drive Struktur

```
Google Drive: Backup/Server/s3debsrv02/
├── system/
│   ├── home/           # /home/benlue Dateien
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

## 🔧 Konfiguration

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
rclone lsd "Google Drive:Backup/Server/s3debsrv02/docker/"
rclone lsd "Google Drive:Backup/Server/s3debsrv02/portainer/"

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

### Einzelne Docker-Volumes wiederherstellen:
```bash
./master-recovery.sh
# -> Option 2: Docker Volumes wiederherstellen
# -> Option 2: Einzelnes Volume wiederherstellen
```

## 📋 Backup-Größen & Zeiten

**Typische Backup-Größen:**
- System-Backup: ~500MB - 2GB
- Docker Volumes: ~100MB - 1GB (je nach Daten)
- Portainer: ~300KB - 1MB
- Vollständiges Backup: ~1-5GB

**Geschätzte Zeiten:**
- Vollständiges Backup: 30-60 Minuten
- Inkrementelles Backup: 5-15 Minuten
- Docker-only Backup: 15-30 Minuten
- Portainer Backup: 1-2 Minuten

## ✅ System Status

✅ Master-Backup-System aktiv
✅ Automatische Backups konfiguriert
✅ Google Drive Verbindung getestet
✅ Recovery-System bereit
✅ 30+ Docker Container werden gesichert
✅ Alte Backup-Skripte archiviert in `backup-scripts-old/`
✅ Backups werden unter `Backup/Server/` gespeichert

## 🎯 Vorteile des Master-Systems

- **Ein Backup-Skript** statt 5+ separater Skripte
- **Ein Recovery-Skript** mit interaktivem Menü
- **Flexible Modi** je nach Bedarf
- **Konsistente Logs** in einer Datei
- **Einfache Wartung** und Updates
- **Vollständige Abdeckung** aller wichtigen Daten

Das System ist jetzt viel einfacher zu verwalten! 🎉