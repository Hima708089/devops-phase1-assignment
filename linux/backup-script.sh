#!/usr/bin/env bash
# Usage: backup-script.sh [daily|manual]
set -euo pipefail          # stop if any command fails
umask 027                  # others get no access to new files

TYPE=${1:-daily}           # first argument, "daily" if empty
[[ $TYPE == daily || $TYPE == manual ]] || { echo "Usage: $0 [daily|manual]"; exit 64; }

DEST=/opt/company-app/backups
FILE="$DEST/$TYPE-$(date +%F_%H%M%S).tar.gz"   # date and time give a unique name

[[ ! -e $FILE ]] || { echo "$FILE already exists"; exit 1; }   # never overwrite

# compress the app folder, leaving out the old backups
tar --acls -czf "$FILE" --exclude=company-app/backups -C /opt company-app

# keep only the newest 7 daily backups
find "$DEST" -name 'daily-*.tar.gz' | sort -r | tail -n +8 | xargs -r rm -f --

echo "Backup created: $FILE"