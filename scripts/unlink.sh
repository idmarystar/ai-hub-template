#!/bin/bash
# link.sh가 만든 연결을 되돌린다. ai-hub 폴더와 다른 파일은 그대로 둔다.
set -euo pipefail
HUB="$(cd "$(dirname "$0")/.." && pwd)"
for l in "$HOME/.claude/skills"/* "$HOME/.agents/skills"/* "$HOME/.codex/AGENTS.md"; do
  [ -L "$l" ] || continue
  case "$(readlink "$l")" in "$HUB"/*) rm "$l"; echo "해제: $l" ;; esac
done
M="$HOME/.claude/CLAUDE.md"
if [ -f "$M" ] && grep -qxF "@$HUB/AGENTS.md" "$M"; then
  rest="$(grep -vxF "@$HUB/AGENTS.md" "$M" || true)"
  printf '%s\n' "$rest" > "$M"
  echo "해제: $M 의 가져오기 줄"
fi
