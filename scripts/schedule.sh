#!/bin/bash
# 매일 오전 9시 정리(review-inbox.sh)를 켜고 끈다. 사용: schedule.sh on | off
# macOS는 launchd에 등록한다. 다른 운영체제는 crontab에 넣을 줄을 보여 준다.
set -euo pipefail
HUB="$(cd "$(dirname "$0")/.." && pwd)"
LABEL="ai-hub.review-inbox"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG="$HOME/Library/Logs/ai-hub-review.log"
case "${1:-}" in on|off) ;; *) echo "사용: schedule.sh on | off"; exit 1 ;; esac
if [ "$(uname)" != "Darwin" ]; then
  echo "crontab -e 로 아래 줄을 넣거나 지우세요."
  echo "0 9 * * * /bin/bash \"$HUB/scripts/review-inbox.sh\" >> \"\$HOME/ai-hub-review.log\" 2>&1"
  exit 0
fi
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
if [ "$1" = off ]; then rm -f "$PLIST"; echo "해제 완료"; exit 0; fi
mkdir -p "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
cat > "$PLIST" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key>
  <array><string>/bin/bash</string><string>$HUB/scripts/review-inbox.sh</string></array>
  <key>StartCalendarInterval</key>
  <dict><key>Hour</key><integer>9</integer><key>Minute</key><integer>0</integer></dict>
  <key>StandardOutPath</key><string>$LOG</string>
  <key>StandardErrorPath</key><string>$LOG</string>
</dict>
</plist>
PL
plutil -lint "$PLIST" >/dev/null
launchctl bootstrap "gui/$(id -u)" "$PLIST"
echo "등록 완료: 매일 오전 9시. 기록: $LOG"
