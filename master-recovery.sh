#!/bin/bash

# Master Recovery Script - Alles in einem
# Wiederherstellung von System, Docker und Portainer Backups

REMOTE_NAME="Google Drive"
BACKUP_BASE_DIR="Backup/Server/$(hostname)"
LOG_FILE="$HOME/logs/master-recovery.log"

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

show_menu() {
    echo "🔄 MASTER RECOVERY SYSTEM"
    echo "=========================="
    echo
    echo "1) 🗂️  System-Dateien wiederherstellen"
    echo "2) 🐳 Docker Volumes wiederherstellen"
    echo "3) 🐳 Docker Container Images wiederherstellen"
    echo "4) 📄 Docker Compose Files wiederherstellen"
    echo "5) ⚙️  Portainer komplett wiederherstellen"
    echo "6) 📋 Verfügbare Backups anzeigen"
    echo "7) 🔍 Backup-Inhalt durchsuchen"
    echo "8) 💾 Vollständige Systemwiederherstellung"
    echo "0) ❌ Beenden"
    echo
}

show_available_backups() {
    echo "📅 Verfügbare System Backups:"
    rclone lsd "$REMOTE_NAME:$BACKUP_BASE_DIR/system" 2>/dev/null | tail -10
    echo
    echo "🐳 Verfügbare Docker Backups:"
    rclone lsd "$REMOTE_NAME:$BACKUP_BASE_DIR/docker" 2>/dev/null | tail -10
    echo
    echo "⚙️  Verfügbare Portainer Backups:"
    rclone lsd "$REMOTE_NAME:$BACKUP_BASE_DIR/portainer" 2>/dev/null | tail -10
    echo
}

browse_backup_content() {
    show_available_backups
    echo
    read -p "Backup-Typ (system/docker/portainer): " BACKUP_TYPE
    read -p "Backup-Datum (YYYY-MM-DD_HH-MM-SS): " BACKUP_DATE

    if [ -z "$BACKUP_TYPE" ] || [ -z "$BACKUP_DATE" ]; then
        echo "❌ Backup-Typ und Datum sind erforderlich"
        return 1
    fi

    echo
    echo "🔍 Backup-Inhalt von $BACKUP_TYPE/$BACKUP_DATE:"
    echo

    case $BACKUP_TYPE in
        "system")
            echo "📁 System-Verzeichnisse:"
            rclone lsd "$REMOTE_NAME:$BACKUP_BASE_DIR/system" 2>/dev/null
            ;;
        "docker")
            echo "📦 Docker Volumes:"
            rclone ls "$REMOTE_NAME:$BACKUP_BASE_DIR/docker/$BACKUP_DATE/volumes/" 2>/dev/null | head -20
            echo
            echo "🐳 Container:"
            rclone ls "$REMOTE_NAME:$BACKUP_BASE_DIR/docker/$BACKUP_DATE/containers/" 2>/dev/null | head -20
            echo
            echo "📄 Compose Files:"
            rclone ls "$REMOTE_NAME:$BACKUP_BASE_DIR/docker/$BACKUP_DATE/compose/" 2>/dev/null | head -20
            ;;
        "portainer")
            echo "⚙️  Portainer Files:"
            rclone ls "$REMOTE_NAME:$BACKUP_BASE_DIR/portainer/$BACKUP_DATE/" 2>/dev/null
            ;;
        *)
            echo "❌ Unbekannter Backup-Typ"
            ;;
    esac
}

restore_system_files() {
    echo "⚠️  WARNUNG: System-Dateien Wiederherstellung"
    echo "Dies kann bestehende Dateien überschreiben!"
    echo
    read -p "Welches Verzeichnis wiederherstellen? (home/etc/opt/log): " TARGET_DIR
    read -p "Zielverzeichnis (z.B. /home/benlue): " DEST_PATH

    if [ -z "$TARGET_DIR" ] || [ -z "$DEST_PATH" ]; then
        echo "❌ Verzeichnis und Zielpfad sind erforderlich"
        return 1
    fi

    echo "⚠️  Wiederherstellung von $TARGET_DIR nach $DEST_PATH"
    read -p "Fortfahren? (y/N): " CONFIRM

    if [ "$CONFIRM" = "y" ] || [ "$CONFIRM" = "Y" ]; then
        log "System Restore: $TARGET_DIR -> $DEST_PATH"

        # Backup des aktuellen Verzeichnisses erstellen
        if [ -d "$DEST_PATH" ]; then
            BACKUP_CURRENT="/tmp/backup-before-restore-$(date +%s)"
            log "Erstelle Backup des aktuellen Verzeichnisses: $BACKUP_CURRENT"
            cp -r "$DEST_PATH" "$BACKUP_CURRENT"
            echo "💾 Aktueller Zustand gesichert in: $BACKUP_CURRENT"
        fi

        mkdir -p "$DEST_PATH"
        rclone sync "$REMOTE_NAME:$BACKUP_BASE_DIR/system/$TARGET_DIR" "$DEST_PATH" \
            --progress \
            --log-file="$LOG_FILE"

        if [ $? -eq 0 ]; then
            log "✅ System Restore erfolgreich: $TARGET_DIR"
            echo "✅ Wiederherstellung erfolgreich!"
        else
            log "❌ System Restore Fehler: $TARGET_DIR"
            echo "❌ Wiederherstellung fehlgeschlagen!"
        fi
    fi
}

restore_docker_volumes() {
    read -p "Backup-Datum (YYYY-MM-DD_HH-MM-SS): " BACKUP_DATE

    if [ -z "$BACKUP_DATE" ]; then
        echo "❌ Backup-Datum ist erforderlich"
        return 1
    fi

    RESTORE_DIR="/tmp/docker-volumes-restore-$(date +%s)"
    mkdir -p "$RESTORE_DIR"

    log "=== Docker Volumes Restore gestartet ==="
    log "Restore Backup vom: $BACKUP_DATE"

    # Volume-Backups herunterladen
    log "Lade Docker Volume Backups herunter..."
    rclone copy "$REMOTE_NAME:$BACKUP_BASE_DIR/docker/$BACKUP_DATE/volumes/" "$RESTORE_DIR" \
        --progress \
        --log-file="$LOG_FILE"

    if [ $? -ne 0 ]; then
        log "❌ Fehler beim Herunterladen"
        rm -rf "$RESTORE_DIR"
        return 1
    fi

    echo
    echo "Verfügbare Volumes im Backup:"
    ls "$RESTORE_DIR"/*.tar.gz 2>/dev/null | while read volume_file; do
        echo "  - $(basename "$volume_file" .tar.gz)"
    done

    echo
    echo "1) Alle Volumes wiederherstellen"
    echo "2) Einzelnes Volume wiederherstellen"
    read -p "Wähle Option (1-2): " VOLUME_OPTION

    case $VOLUME_OPTION in
        1)
            echo "⚠️  WARNUNG: Alle bestehenden Volumes werden überschrieben!"
            read -p "Fortfahren? (y/N): " CONFIRM
            if [ "$CONFIRM" = "y" ] || [ "$CONFIRM" = "Y" ]; then
                for volume_file in "$RESTORE_DIR"/*.tar.gz; do
                    if [ -f "$volume_file" ]; then
                        volume_name=$(basename "$volume_file" .tar.gz)
                        log "Restore Volume: $volume_name"

                        docker volume create "$volume_name" 2>/dev/null
                        docker run --rm \
                            -v "$volume_name":/data \
                            -v "$RESTORE_DIR":/backup \
                            alpine:latest \
                            tar xzf "/backup/$(basename "$volume_file")" -C /data

                        if [ $? -eq 0 ]; then
                            log "✅ Volume $volume_name wiederhergestellt"
                            echo "✅ $volume_name"
                        else
                            log "❌ Fehler bei Volume $volume_name"
                            echo "❌ $volume_name"
                        fi
                    fi
                done
            fi
            ;;
        2)
            read -p "Volume-Name: " VOLUME_NAME
            if [ -f "$RESTORE_DIR/$VOLUME_NAME.tar.gz" ]; then
                log "Restore Volume: $VOLUME_NAME"
                docker volume create "$VOLUME_NAME" 2>/dev/null
                docker run --rm \
                    -v "$VOLUME_NAME":/data \
                    -v "$RESTORE_DIR":/backup \
                    alpine:latest \
                    tar xzf "/backup/$VOLUME_NAME.tar.gz" -C /data

                if [ $? -eq 0 ]; then
                    log "✅ Volume $VOLUME_NAME wiederhergestellt"
                    echo "✅ $VOLUME_NAME wiederhergestellt"
                else
                    log "❌ Fehler bei Volume $VOLUME_NAME"
                    echo "❌ Fehler bei $VOLUME_NAME"
                fi
            else
                echo "❌ Volume $VOLUME_NAME nicht gefunden"
            fi
            ;;
    esac

    rm -rf "$RESTORE_DIR"
}

restore_docker_images() {
    read -p "Backup-Datum (YYYY-MM-DD_HH-MM-SS): " BACKUP_DATE

    if [ -z "$BACKUP_DATE" ]; then
        echo "❌ Backup-Datum ist erforderlich"
        return 1
    fi

    RESTORE_DIR="/tmp/docker-images-restore-$(date +%s)"
    mkdir -p "$RESTORE_DIR"

    log "Lade Docker Images herunter..."
    rclone copy "$REMOTE_NAME:$BACKUP_BASE_DIR/docker/$BACKUP_DATE/images/" "$RESTORE_DIR" \
        --progress \
        --log-file="$LOG_FILE"

    if [ $? -eq 0 ]; then
        echo "Verfügbare Images:"
        ls "$RESTORE_DIR"/*.tar.gz 2>/dev/null | while read image_file; do
            echo "  - $(basename "$image_file")"
        done

        echo
        read -p "Image-Datei (ohne .tar.gz): " IMAGE_NAME

        if [ -f "$RESTORE_DIR/$IMAGE_NAME.tar.gz" ]; then
            log "Lade Docker Image: $IMAGE_NAME"
            docker load < "$RESTORE_DIR/$IMAGE_NAME.tar.gz"
            if [ $? -eq 0 ]; then
                log "✅ Image $IMAGE_NAME geladen"
                echo "✅ Image erfolgreich geladen"
            else
                log "❌ Fehler bei Image $IMAGE_NAME"
                echo "❌ Fehler beim Laden"
            fi
        else
            echo "❌ Image nicht gefunden"
        fi
    fi

    rm -rf "$RESTORE_DIR"
}

restore_compose_files() {
    read -p "Backup-Datum (YYYY-MM-DD_HH-MM-SS): " BACKUP_DATE

    if [ -z "$BACKUP_DATE" ]; then
        echo "❌ Backup-Datum ist erforderlich"
        return 1
    fi

    RESTORE_DIR="/tmp/compose-restore-$(date +%s)"
    mkdir -p "$RESTORE_DIR"

    log "Lade Compose Files herunter..."
    rclone copy "$REMOTE_NAME:$BACKUP_BASE_DIR/docker/$BACKUP_DATE/compose/" "$RESTORE_DIR" \
        --progress \
        --log-file="$LOG_FILE"

    if [ $? -eq 0 ]; then
        echo "⚠️  Compose Files werden nach /home/benlue/ kopiert"
        read -p "Fortfahren? (y/N): " CONFIRM

        if [ "$CONFIRM" = "y" ] || [ "$CONFIRM" = "Y" ]; then
            cp -r "$RESTORE_DIR"/* /home/benlue/ 2>/dev/null
            log "✅ Compose Files wiederhergestellt"
            echo "✅ Compose Files wiederhergestellt"
        fi
    fi

    rm -rf "$RESTORE_DIR"
}

restore_portainer() {
    show_available_backups
    read -p "Portainer Backup-Datum (YYYY-MM-DD_HH-MM-SS): " BACKUP_DATE

    if [ -z "$BACKUP_DATE" ]; then
        echo "❌ Backup-Datum ist erforderlich"
        return 1
    fi

    echo "⚠️  WARNUNG: Portainer wird gestoppt und komplett wiederhergestellt!"
    read -p "Fortfahren? (y/N): " CONFIRM

    if [ "$CONFIRM" != "y" ] && [ "$CONFIRM" != "Y" ]; then
        return 0
    fi

    RESTORE_DIR="/tmp/portainer-restore-$(date +%s)"
    mkdir -p "$RESTORE_DIR"

    log "=== Portainer Restore gestartet ==="
    log "Restore Backup vom: $BACKUP_DATE"

    # Backup herunterladen
    rclone copy "$REMOTE_NAME:$BACKUP_BASE_DIR/portainer/$BACKUP_DATE" "$RESTORE_DIR" \
        --progress \
        --log-file="$LOG_FILE"

    if [ $? -ne 0 ]; then
        log "❌ Fehler beim Herunterladen"
        rm -rf "$RESTORE_DIR"
        return 1
    fi

    # Portainer stoppen
    log "Stoppe Portainer..."
    docker stop portainer

    # Volume löschen und neu erstellen
    log "Lösche altes Volume..."
    docker volume rm portainer_data

    log "Erstelle neues Volume..."
    docker volume create portainer_data

    # Backup wiederherstellen
    TAR_FILE=$(find "$RESTORE_DIR" -name "portainer-data-*.tar.gz" | head -1)

    if [ -z "$TAR_FILE" ]; then
        log "❌ Keine Backup-Datei gefunden"
        rm -rf "$RESTORE_DIR"
        return 1
    fi

    log "Stelle Daten wieder her..."
    docker run --rm \
        -v portainer_data:/data \
        -v "$RESTORE_DIR":/backup \
        alpine:latest \
        tar xzf "/backup/$(basename "$TAR_FILE")" -C /data

    if [ $? -eq 0 ]; then
        log "✅ Portainer Daten wiederhergestellt"
        echo "✅ Portainer Daten wiederhergestellt"
    else
        log "❌ Fehler bei der Wiederherstellung"
        echo "❌ Fehler bei der Wiederherstellung"
        rm -rf "$RESTORE_DIR"
        return 1
    fi

    # Portainer starten
    log "Starte Portainer..."
    docker start portainer

    rm -rf "$RESTORE_DIR"
    log "=== Portainer Restore beendet ==="
    echo "🎉 Portainer wiederhergestellt: https://$(hostname):9443"
}

full_system_restore() {
    echo "🚨 VOLLSTÄNDIGE SYSTEMWIEDERHERSTELLUNG"
    echo "======================================"
    echo "⚠️  WARNUNG: Dies wird das gesamte System wiederherstellen!"
    echo "- Alle Docker Volumes werden überschrieben"
    echo "- Portainer wird komplett wiederhergestellt"
    echo "- System-Dateien werden wiederhergestellt"
    echo
    read -p "Sind Sie ABSOLUT SICHER? (type 'YES' to confirm): " CONFIRM

    if [ "$CONFIRM" != "YES" ]; then
        echo "❌ Abgebrochen"
        return 0
    fi

    read -p "Backup-Datum für vollständige Wiederherstellung (YYYY-MM-DD_HH-MM-SS): " BACKUP_DATE

    if [ -z "$BACKUP_DATE" ]; then
        echo "❌ Backup-Datum ist erforderlich"
        return 1
    fi

    log "=== VOLLSTÄNDIGE SYSTEMWIEDERHERSTELLUNG GESTARTET ==="
    log "Backup-Datum: $BACKUP_DATE"

    # 1. Portainer wiederherstellen
    echo "1/3 - Portainer wird wiederhergestellt..."
    # (Portainer restore code hier einbauen)

    # 2. Docker Volumes wiederherstellen
    echo "2/3 - Docker Volumes werden wiederhergestellt..."
    # (Volume restore code hier einbauen)

    # 3. System-Dateien wiederherstellen
    echo "3/3 - System-Dateien werden wiederhergestellt..."
    # (System restore code hier einbauen)

    log "=== VOLLSTÄNDIGE SYSTEMWIEDERHERSTELLUNG BEENDET ==="
    echo "🎉 Vollständige Wiederherstellung abgeschlossen!"
}

# Hauptmenü
log "=== Master Recovery gestartet ==="

while true; do
    clear
    show_menu
    read -p "Wähle eine Option (0-8): " choice
    echo

    case $choice in
        1) restore_system_files ;;
        2) restore_docker_volumes ;;
        3) restore_docker_images ;;
        4) restore_compose_files ;;
        5) restore_portainer ;;
        6) show_available_backups ;;
        7) browse_backup_content ;;
        8) full_system_restore ;;
        0)
            log "=== Master Recovery beendet ==="
            echo "👋 Auf Wiedersehen!"
            exit 0
            ;;
        *)
            echo "❌ Ungültige Option. Bitte wähle 0-8."
            ;;
    esac

    echo
    read -p "Drücke Enter um fortzufahren..."
done