#!/bin/zsh
# Переподписывает и переставляет LockWords на айфон, если с прошлой установки прошло больше 4 дней.
# Бесплатный профиль живёт 7 дней; launchd запускает скрипт каждый час, так что шансов поймать телефон много.
# Запуск вручную с флагом --force ставит сразу.

set -u
DIR="$HOME/LockWords"
# UDID телефона: из LOCKWORDS_UDID или первый подключённый физический iPhone.
UDID="${LOCKWORDS_UDID:-$(xcrun devicectl list devices 2>/dev/null | awk '/iPhone/ && /physical/ { for (i = 1; i <= NF; i++) if ($i ~ /^[0-9A-F]{8}-[0-9A-F]{16}$/) { print $i; exit } }')}"
[[ -n "$UDID" ]] || { print -r -- "$(date '+%F %T') no iPhone found" >> "$HOME/LockWords/reinstall.log"; exit 0; }
STAMP="$DIR/.last_install"
LOG="$DIR/reinstall.log"
APP="$DIR/build/Build/Products/Release-iphoneos/LockWords.app"

log() { print -r -- "$(date '+%F %T') $*" >> "$LOG"; }

if [[ "${1:-}" != "--force" && -f "$STAMP" ]]; then
  age=$(( $(date +%s) - $(stat -f %m "$STAMP") ))
  (( age < 4 * 86400 )) && exit 0
fi

if ! xcrun devicectl list devices 2>/dev/null | grep -q "$UDID.*\(connected\|available\)"; then
  log "phone not reachable, will retry next hour"
  exit 0
fi

# Удаляем закэшированные профили LockWords, чтобы Xcode выписал свежий на 7 дней.
for d in "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles" "$HOME/Library/MobileDevice/Provisioning Profiles"; do
  [[ -d "$d" ]] || continue
  for p in "$d"/*.mobileprovision(N); do
    security cms -D -i "$p" 2>/dev/null | grep -q "com.ykoleda.lockwords" && rm -f "$p"
  done
done

cd "$DIR" || exit 1
if ! xcodebuild -project LockWords.xcodeproj -scheme LockWords -destination 'generic/platform=iOS' \
     -configuration Release -allowProvisioningUpdates -derivedDataPath build build >> "$LOG.build" 2>&1; then
  log "build failed, see $LOG.build"
  exit 1
fi

if xcrun devicectl device install app --device "$UDID" "$APP" >> "$LOG.build" 2>&1; then
  touch "$STAMP"
  log "installed OK"
else
  log "install failed (phone locked?), will retry next hour"
fi
