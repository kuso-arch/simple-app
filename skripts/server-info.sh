```bash
#!/bin/bash

set -e

LOG_FILE="server-info.log"
SERVICES_OK=0
SERVICES_FAIL=0

show_help() {
    cat << EOF
Использование: $0 [URL...] [--help]

Собирает информацию о системе и проверяет доступность сервисов.

Опции:
  --help    Показать эту справку
  URL       Проверить доступность сервиса по указанному адресу

Примеры:
  $0
  $0 http://localhost:5000/health http://localhost:8080/health
EOF
    exit 0
}

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

system_info() {
    log "=== Server Diagnostics ==="
    log "Hostname: $(hostname)"
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        log "OS: $NAME $VERSION"
    else
        log "OS: Unknown"
    fi
    log "Kernel: $(uname -r)"
    log "Uptime: $(uptime -p | sed 's/up //')"
}

resources() {
    log "=== Resources ==="
    if command -v top &> /dev/null; then
        log "CPU: $(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1) us, $(top -bn1 | grep "Cpu(s)" | awk '{print $4}' | cut -d'%' -f1) sy"
    fi
    if command -v free &> /dev/null; then
        log "RAM: $(free -h | awk '/^Mem:/ {print $3 "/" $2}')"
    fi
    if command -v df &> /dev/null; then
        log "Disk /: $(df -h / | awk 'NR==2 {print $3 "/" $2 " (" $5 ")"}')"
    fi
}

docker_info() {
    if command -v docker &> /dev/null && docker info &> /dev/null; then
        log "=== Docker ==="
        docker ps --format "table {{.ID}}\t{{.Image}}\t{{.Status}}" | while read line; do log "$line"; done
    else
        log "=== Docker ==="
        log "Docker not available"
    fi
}

check_service() {
    url="$1"
    if command -v curl &> /dev/null; then
        start=$(date +%s%3N)
        if curl -s -f -o /dev/null "$url" -w "%{http_code}" | grep -q "200"; then
            end=$(date +%s%3N)
            duration=$((end - start))
            log "[OK] $url (200, ${duration}ms)"
            ((SERVICES_OK++))
        else
            log "[FAIL] $url (connection refused)"
            ((SERVICES_FAIL++))
        fi
    else
        log "[ERROR] curl not available"
    fi
}

for arg in "$@"; do
    if [[ "$arg" == "--help" ]]; then
        show_help
    fi
done

log ""
system_info
resources
docker_info

if [ $# -gt 0 ]; then
    log "=== Service Health Checks ==="
    for url in "$@"; do
        if [[ "$url" != "--help" ]]; then
            check_service "$url"
        fi
    done
    log "Result: $SERVICES_OK/$((SERVICES_OK + SERVICES_FAIL)) services healthy"
    if [ $SERVICES_FAIL -gt 0 ]; then
        exit 1
    fi
else
    log "=== No services to check ==="
fi

exit 0