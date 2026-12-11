#!/usr/bin/env bash
# Usage: server-health.sh <log-file>

if [[ $# -ne 1 ]]; then
    echo "Usage: $0 <log-file>"
    exit 64
fi

LOG=$1
[[ -d $LOG ]] && { echo "$LOG is a directory"; exit 64; }
touch "$LOG" 2>/dev/null || { echo "Cannot write to $LOG"; exit 64; }

STATUS=0
log() { echo "$(date '+%F %T') [$1] $2" | tee -a "$LOG"; }

# Thresholds (can be changed when running the script)
CPU_WARN=${CPU_WARN:-80}
MEM_WARN=${MEM_WARN:-80}
DISK_WARN=${DISK_WARN:-80}
DISK_CRIT=${DISK_CRIT:-90}

for v in CPU_WARN MEM_WARN DISK_WARN DISK_CRIT; do
    [[ ${!v} =~ ^[0-9]+$ ]] || { echo "$v must be a number"; exit 64; }
done

# CPU: 100 minus the idle percentage
IDLE=$(LC_ALL=C vmstat 1 2 | tail -1 | awk '{print $15}')
CPU=$((100 - IDLE))
if (( CPU >= CPU_WARN )); then log WARNING "CPU ${CPU}%"; else log OK "CPU ${CPU}%"; fi

# Memory: used percentage
MEM=$(free | awk '/^Mem:/ {printf "%d", ($2-$7)*100/$2}')
if (( MEM >= MEM_WARN )); then log WARNING "Memory ${MEM}%"; else log OK "Memory ${MEM}%"; fi

# Disk: main partition
DISK=$(df -P / | awk 'NR==2 {print $5}' | tr -d '%')
if (( DISK >= DISK_CRIT )); then
    log CRITICAL "Disk ${DISK}%"; STATUS=2
elif (( DISK >= DISK_WARN )); then
    log WARNING "Disk ${DISK}%"
else
    log OK "Disk ${DISK}%"
fi

# Is NGINX running?
if pgrep -x nginx >/dev/null; then
    log OK "NGINX is running"
else
    log CRITICAL "NGINX is not running"; STATUS=2
fi

# Are ports 80 and 443 listening?
for PORT in 80 443; do
    if [[ -n $(ss -ltnH "sport = :$PORT") ]]; then
        log OK "Port $PORT is listening"
    else
        log CRITICAL "Port $PORT is not listening"; STATUS=2
    fi
done

# Are the backends responding?
for URL in http://127.0.0.1:3000/ http://127.0.0.1:5000/health; do
    CODE=$(curl -s -o /dev/null -m 5 -w '%{http_code}' "$URL")
    if [[ $CODE == 200 ]]; then
        log OK "$URL returned $CODE"
    else
        log CRITICAL "$URL returned $CODE"; STATUS=2
    fi
done

exit $STATUS
