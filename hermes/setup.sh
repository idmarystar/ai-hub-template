#!/bin/bash
# Hermes Agent에 ai-hub 스킬을 연결하고 예약 작업 두 개를 등록한다. 사용: setup.sh on | off
#   매일 08:30         worklog-daily   전날 작업 기록
#   매주 월요일 08:45  worklog-weekly  지난주 요약, 장기 메모리와 메모리 목차 갱신
# 다시 실행해도 된다. 같은 이름의 예약 작업이 있으면 건너뛴다.
# 시간대는 Hermes 설정을 따른다. 따로 정하려면: HUB_TZ=Asia/Seoul bash hermes/setup.sh on
set -euo pipefail
HUB="$(cd "$(dirname "$0")/.." && pwd)"
SKILLS="$HUB/skills"
export PATH="$HOME/.local/bin:$PATH"
case "${1:-}" in on|off) ;; *) echo "사용: setup.sh on | off"; exit 1 ;; esac
command -v hermes >/dev/null || { echo "중단: hermes가 없습니다. hermes/README.md를 보고 먼저 설치하세요."; exit 1; }

# 외부 스킬 폴더 목록에서 이 저장소만 넣거나 뺀다. 이미 등록된 다른 폴더는 그대로 둔다.
edit_dirs='
import json, sys
mode, mine, raw = sys.argv[1:]
dirs = json.loads(raw) if raw.strip() else []
dirs = [dirs] if isinstance(dirs, str) and dirs else (dirs or [])
assert isinstance(dirs, list)
new = [d for d in dirs if d != mine] + ([mine] if mode == "on" else [])
if new != dirs:
    print(json.dumps(new, ensure_ascii=False))
'
current="$(hermes config get skills.external_dirs --json 2>/dev/null || true)"
dirs="$(python3 -c "$edit_dirs" "$1" "$SKILLS" "$current" 2>/dev/null)" || {
  echo "중단: Hermes의 skills.external_dirs 설정을 읽지 못했습니다. 직접 확인하세요: $current"; exit 1; }
[ -z "$dirs" ] || hermes config set skills.external_dirs "$dirs" >/dev/null

jobs="$(hermes cron list --all)"
has() { printf '%s\n' "$jobs" | grep -qw -- "$1"; }

if [ "$1" = off ]; then
  for name in worklog-daily worklog-weekly; do
    if has "$name"; then hermes cron remove "$name"; fi
  done
  echo "해제 완료. 지금까지 만든 기록은 그대로 둡니다."
  exit 0
fi

add() {  # $1 이름(스킬 이름과 같다), $2 시각, $3 할 일
  if has "$1"; then echo "건너뜀: 예약 작업 $1 이 이미 있습니다."; return; fi
  hermes cron create "$2" "$3" --name "$1" --skill "$1" --workdir "$HUB" ${HUB_TZ:+--timezone "$HUB_TZ"}
}
add worklog-daily "30 8 * * *" "worklog-daily 스킬을 따라 어제까지 빠진 일일 작업 기록을 만든다."
add worklog-weekly "45 8 * * 1" "worklog-weekly 스킬을 따라 지난주 요약을 만들고 장기 메모리와 메모리 목차를 갱신한다."
echo "연결 완료. 예약 작업은 gateway가 떠 있어야 돈다. 확인: hermes cron status"
