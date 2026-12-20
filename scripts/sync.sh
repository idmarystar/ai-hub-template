#!/bin/bash
# 여러 컴퓨터의 ai-hub를 내 비공개 GitHub 저장소로 맞춘다. 받은 뒤 올린다.
# 공개 저장소이거나 충돌이 나면 멈춘다. 강제 push는 하지 않는다.
set -euo pipefail
cd "$(dirname "$0")/.."
url="$(git remote get-url origin 2>/dev/null)" || { echo "중단: origin이 없습니다. 비공개 저장소를 먼저 연결하세요."; exit 1; }
repo="$(printf '%s' "$url" | sed -E 's#/*$##; s#\.git$##; s#^.*[:/]([^/:]+/[^/]+)$#\1#')"
# 로그인 없이 열리면 공개 저장소다. 개인 기록이 공개되지 않게 막는다.
code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 15 "${HUB_GITHUB_URL:-https://github.com}/$repo" || true)"
case "$code" in
  404) ;;
  200) echo "중단: $repo 는 공개 저장소입니다. 개인 기록은 비공개 저장소에만 올리세요."; exit 1 ;;
  *) echo "중단: 저장소가 비공개인지 확인하지 못했습니다 (응답 $code)."; exit 1 ;;
esac
branch="$(git symbolic-ref --short HEAD)"
git fetch -q origin
if git rev-parse -q --verify "origin/$branch" >/dev/null && ! git rebase -q --autostash "origin/$branch"; then
  git rebase --abort || true
  echo "중단: 다른 컴퓨터의 변경과 충돌합니다. 직접 확인하세요."
  exit 1
fi
git push -q -u origin "$branch"
echo "동기화 완료: $(git log --oneline -1)"
