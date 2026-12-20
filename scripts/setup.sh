#!/bin/bash
# 처음 한 번 실행한다. 다시 실행해도 된다. 되돌리기: bash scripts/unlink.sh
# 기존 스킬과 지침은 옮기거나 지우지 않는다. 같은 이름이 있으면 건너뛰고 알려 준다.
set -euo pipefail
HUB="$(cd "$(dirname "$0")/.." && pwd)"
if [ "$HUB" != "$HOME/ai-hub" ]; then
  echo "중단: 이 폴더를 ~/ai-hub 에 두어야 합니다. 지침 속 경로가 ~/ai-hub 기준입니다."
  echo "지금 위치: $HUB"
  exit 1
fi
command -v git >/dev/null || { echo "중단: git이 필요합니다."; exit 1; }
cd "$HUB"
[ -d .git ] || git init -q -b main
git config core.hooksPath .githooks
bash scripts/link.sh
echo
echo "설치 완료. 다음 할 일:"
echo "1. memory/profile.md 와 memory/preferences.md 를 내 정보로 고친다"
echo "2. AI에게 'ai-hub 공용 지침으로 올려줘: <규칙>' 이라고 말해 본다"
echo "3. bash scripts/review-inbox.sh 로 정리해 보고 inbox/reports/ 를 확인한다"
