#!/bin/bash

# Master Backup Script - Alles in einem
# Erstellt vollständige Backups von System, Docker und Portainer

REMOTE_NAME="Google Drive"
BACKUP_BASE_DIR="Backup/Server/$(hostname)"
LOG_FILE="$HOME/logs/master-backup.log"
DATE=$(date +%Y-%m-%d_%H-%M-%S)
TEMP_DIR="/tmp/master-backup-$DATE"

# Backup-Modi
BACKUP_MODE=${1:-"full"}  # full, incremental, docker-only

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

show_usage() {
    echo "Usage: $0 [mode]"
    echo "Modes:"
    echo "  full        - Vollständiges Backup (System + Docker + Portainer)"
    echo "  incremental - Nur wichtige tägliche Dateien"
    echo "  docker-only - Nur Docker Container und Volumes"
    echo "  portainer   - Nur Portainer"
    echo "  system-only - Nur System-Dateien"
    exit 1
}

case $BACKUP_MODE in
    "help"|"-h"|"--help") show_usage ;;
esac

log "=== Master Backup gestartet (Modus: $BACKUP_MODE) ==="

# Temp-Verzeichnis erstellen
mkdir -p "$TEMP_DIR"/{system,docker,portainer}

# 1. SYSTEM BACKUP
if [[ "$BACKUP_MODE" == "full" || "$BACKUP_MODE" == "system-only" ]]; then
    log "🗂️  SYSTEM BACKUP wird erstellt..."

    # System-Verzeichnisse
    SYSTEM_DIRS=(
        "/home/benlue"
        "/etc"
        "/opt"
        "/var/log"
    )

    # Exclude-File erstellen
    EXCLUDE_FILE="/tmp/master-exclude-$(date +%s).txt"
    cat > "$EXCLUDE_FILE" << 'EOF'
*.tmp
*.cache
**/Cache/**
**/cache/**
**/.cache/**
**/.local/share/Trash/**
**/.thumbnails/**
**/.mozilla/firefox/*/Cache/**
**/.config/google-chrome/*/Cache/**
**/.config/chromium/**
**/.config/Code/**
**/.config/discord/**
**/.config/Slack/**
**/node_modules/**
**/__pycache__/**
*.pyc
*.log
**/.kde/**
**/.wine/**
**/Temp/**
**/tmp/**
EOF

    # System-Verzeichnisse sichern
    for DIR in "${SYSTEM_DIRS[@]}"; do
        if [ -d "$DIR" ]; then
            DIRNAME=$(basename "$DIR")
            if [ "$DIRNAME" = "benlue" ]; then
                DIRNAME="home"
            fi

            log "  📁 Sichere $DIR"
            rclone sync "$DIR" "$REMOTE_NAME:$BACKUP_BASE_DIR/system/$DIRNAME" \
                --exclude-from="$EXCLUDE_FILE" \
                --log-file="$LOG_FILE" \
                --log-level ERROR \
                --transfers 4 \
                --checkers 8 \
                --drive-chunk-size 64M

            if [ $? -eq 0 ]; then
                log "    ✅ $DIR erfolgreich"
            else
                log "    ❌ Fehler bei $DIR"
            fi
        fi
    done

    rm -f "$EXCLUDE_FILE"
fi

# 2. DOCKER BACKUP
if [[ "$BACKUP_MODE" == "full" || "$BACKUP_MODE" == "docker-only" ]]; then
    log "🐳 DOCKER BACKUP wird erstellt..."

    mkdir -p "$TEMP_DIR/docker"/{volumes,containers,compose,images,configs}

    # Docker Compose Files sichern
    log "  📄 Docker Compose Files..."
    find /home/benlue -name "docker-compose.yml" -o -name "docker-compose.yaml" 2>/dev/null | while read compose_file; do
        if [ -f "$compose_file" ]; then
            rel_path=${compose_file#/home/benlue/}
            target_dir="$TEMP_DIR/docker/compose/$(dirname "$rel_path")"
            mkdir -p "$target_dir"
            cp "$compose_file" "$target_dir/"
        fi
    done

    # .env Files sichern
    find /home/benlue -name ".env" -path "*/Docker/*" 2>/dev/null | while read env_file; do
        if [ -f "$env_file" ]; then
            rel_path=${env_file#/home/benlue/}
            target_dir="$TEMP_DIR/docker/compose/$(dirname "$rel_path")"
            mkdir -p "$target_dir"
            cp "$env_file" "$target_dir/"
        fi
    done

    # Container-Informationen exportieren
    log "  🐳 Container-Informationen..."
    docker ps -a --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}" > "$TEMP_DIR/docker/configs/docker-ps-all.txt"
    docker images --format "table {{.Repository}}\t{{.Tag}}\t{{.ID}}\t{{.Size}}" > "$TEMP_DIR/docker/configs/docker-images.txt"
    docker system df > "$TEMP_DIR/docker/configs/docker-system-df.txt"
    docker network ls > "$TEMP_DIR/docker/configs/docker-networks.txt"
    docker volume ls > "$TEMP_DIR/docker/configs/docker-volumes-list.txt"

    # Container-Details
    docker ps -a --format "{{.Names}}" | while read container; do
        if [ ! -z "$container" ]; then
            docker inspect "$container" > "$TEMP_DIR/docker/containers/${container}-inspect.json" 2>/dev/null
            docker logs --tail 100 "$container" > "$TEMP_DIR/docker/containers/${container}-logs.txt" 2>/dev/null
        fi
    done

    # Docker Volumes sichern (nur benannte Volumes)
    log "  📦 Docker Volumes..."
    docker volume ls --format "{{.Name}}" | grep -v "^[a-f0-9]\{64\}$" | while read volume; do
        if [ ! -z "$volume" ]; then
            log "    Volume: $volume"
            docker run --rm \
                -v "$volume":/data \
                -v "$TEMP_DIR/docker/volumes":/backup \
                alpine:latest \
                tar czf "/backup/${volume}.tar.gz" -C /data . 2>/dev/null

            if [ $? -eq 0 ]; then
                log "      ✅ $volume"
            else
                log "      ❌ $volume"
            fi
        fi
    done

    # Wichtige Container als Images exportieren
    log "  💾 Container Images..."
    IMPORTANT_CONTAINERS=("portainer" "pihole" "nginx-proxy-manager" "grafana")

    for container in "${IMPORTANT_CONTAINERS[@]}"; do
        if docker ps -a --format "{{.Names}}" | grep -q "^${container}$"; then
            log "    Image: $container"
            docker commit "$container" "${container}-backup:$DATE" 2>/dev/null
            docker save "${container}-backup:$DATE" | gzip > "$TEMP_DIR/docker/images/${container}-backup-$DATE.tar.gz" 2>/dev/null
            docker rmi "${container}-backup:$DATE" 2>/dev/null

            if [ -f "$TEMP_DIR/docker/images/${container}-backup-$DATE.tar.gz" ]; then
                log "      ✅ $container"
            else
                log "      ❌ $container"
            fi
        fi
    done

    # Docker Backup zu Google Drive hochladen
    log "  ☁️  Docker Backup upload..."
    rclone copy "$TEMP_DIR/docker" "$REMOTE_NAME:$BACKUP_BASE_DIR/docker/$DATE" \
        --log-file="$LOG_FILE" \
        --log-level ERROR \
        --transfers 4 \
        --checkers 8

    if [ $? -eq 0 ]; then
        log "    ✅ Docker Backup erfolgreich"
    else
        log "    ❌ Docker Backup Fehler"
    fi
fi

# 3. PORTAINER BACKUP
if [[ "$BACKUP_MODE" == "full" || "$BACKUP_MODE" == "portainer" ]]; then
    log "⚙️  PORTAINER BACKUP wird erstellt..."

    mkdir -p "$TEMP_DIR/portainer"

    # Portainer Volume exportieren
    docker run --rm \
        -v portainer_data:/data \
        -v "$TEMP_DIR/portainer":/backup \
        alpine:latest \
        tar czf "/backup/portainer-data-$DATE.tar.gz" -C /data . 2>/dev/null

    if [ $? -eq 0 ]; then
        log "  ✅ Portainer Volume exportiert"
    else
        log "  ❌ Portainer Volume Fehler"
    fi

    # Portainer Container-Info
    docker inspect portainer > "$TEMP_DIR/portainer/portainer-container-info-$DATE.json" 2>/dev/null
    docker exec portainer ps aux > "$TEMP_DIR/portainer/portainer-processes-$DATE.txt" 2>/dev/null || true

    # Portainer Backup zu Google Drive hochladen
    log "  ☁️  Portainer Backup upload..."
    rclone copy "$TEMP_DIR/portainer" "$REMOTE_NAME:$BACKUP_BASE_DIR/portainer/$DATE" \
        --log-file="$LOG_FILE" \
        --log-level ERROR \
        --transfers 2 \
        --checkers 4

    if [ $? -eq 0 ]; then
        log "  ✅ Portainer Backup erfolgreich"
    else
        log "  ❌ Portainer Backup Fehler"
    fi
fi

# 4. INCREMENTAL BACKUP (nur bei incremental mode)
if [[ "$BACKUP_MODE" == "incremental" ]]; then
    log "📋 INCREMENTAL BACKUP wird erstellt..."

    DAILY_DIRS=(
        "/home/benlue/Bilder"
        "/home/benlue/bin"
        "/home/benlue/.config"
        "/etc"
    )

    EXCLUDE_FILE="/tmp/master-incremental-exclude-$(date +%s).txt"
    cat > "$EXCLUDE_FILE" << 'EOF'
*.tmp
*.cache
**/Cache/**
**/.cache/**
**/.local/share/**
**/.mozilla/**
**/.config/google-chrome/**
**/.config/chromium/**
**/.config/Code/**
**/.config/discord/**
**/.config/Slack/**
**/.kde/**
**/.wine/**
**/node_modules/**
**/__pycache__/**
*.pyc
*.log
EOF

    for DIR in "${DAILY_DIRS[@]}"; do
        if [ -d "$DIR" ]; then
            DIRNAME=$(basename "$DIR")
            if [ "$DIR" = "/home/benlue/.config" ]; then
                DIRNAME="config"
            fi

            log "  📁 Incremental: $DIR"
            rclone copy "$DIR" "$REMOTE_NAME:$BACKUP_BASE_DIR/incremental/$DIRNAME" \
                --exclude-from="$EXCLUDE_FILE" \
                --update \
                --log-file="$LOG_FILE" \
                --log-level ERROR \
                --transfers 2 \
                --checkers 4

            if [ $? -eq 0 ]; then
                log "    ✅ $DIR"
            else
                log "    ❌ $DIR"
            fi
        fi
    done

    rm -f "$EXCLUDE_FILE"
fi

# Cleanup
rm -rf "$TEMP_DIR"

# Alte Backups bereinigen
if [[ "$BACKUP_MODE" == "full" ]]; then
    log "🧹 Bereinige alte Backups..."
    # Docker Backups älter als 14 Tage
    rclone delete "$REMOTE_NAME:$BACKUP_BASE_DIR/docker" --min-age 14d --log-level ERROR
    # Portainer Backups älter als 30 Tage
    rclone delete "$REMOTE_NAME:$BACKUP_BASE_DIR/portainer" --min-age 30d --log-level ERROR
fi

# Status anzeigen
BACKUP_SIZE=$(rclone size "$REMOTE_NAME:$BACKUP_BASE_DIR" --json | jq -r '.bytes' 2>/dev/null | numfmt --to=iec 2>/dev/null || echo "Unknown")
log "=== Master Backup beendet ==="
log "Backup-Größe gesamt: $BACKUP_SIZE"
log "Google Drive Speicher:"
rclone about "$REMOTE_NAME:" | tee -a "$LOG_FILE"

echo
echo "✅ Master Backup ($BACKUP_MODE) abgeschlossen!"
echo "📊 Logs: $LOG_FILE"
echo "☁️  Google Drive: Backup/Server/$(hostname)/"