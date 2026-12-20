#!/bin/bash
# 스킬과 공용 지침을 각 AI가 읽는 위치에 링크한다. 스킬을 추가하거나 지운 뒤 다시 실행한다.
# 이 저장소를 가리키는 링크만 만들고 고친다. 다른 파일과 링크는 건드리지 않는다.
set -euo pipefail
HUB="$(cd "$(dirname "$0")/.." && pwd)"

ours() { [ -L "$1" ] && case "$(readlink "$1")" in "$HUB"/*) true ;; *) false ;; esac; }

for T in "$HOME/.claude/skills" "$HOME/.agents/skills"; do
  mkdir -p "$T"
  for l in "$T"/*; do   # 지운 스킬의 깨진 링크 정리
    if ours "$l" && [ ! -e "$l" ]; then rm "$l"; echo "정리: $l"; fi
  done
  for s in "$HUB"/skills/*/; do
    s="${s%/}"; l="$T/$(basename "$s")"
    [ -f "$s/SKILL.md" ] || continue
    if { [ -e "$l" ] || [ -L "$l" ]; } && ! ours "$l"; then
      echo "건너뜀: $l 이 이미 있습니다."
      continue
    fi
    ln -sfn "$s" "$l"
  done
  echo "스킬 링크 완료: $T"
done

# Codex 공용 지침
C="$HOME/.codex/AGENTS.md"
mkdir -p "$HOME/.codex"
if { [ -e "$C" ] || [ -L "$C" ]; } && ! ours "$C"; then
  echo "건너뜀: $C 가 이미 있습니다. 내용을 AGENTS.md에 직접 합친 뒤 그 파일을 치우고 다시 실행하세요."
else
  ln -sfn "$HUB/AGENTS.md" "$C"
  echo "지침 링크 완료: $C"
fi

# Claude Code 공용 지침: 기존 내용은 두고 가져오기 한 줄만 추가
M="$HOME/.claude/CLAUDE.md"
touch "$M"
if ! grep -qxF "@$HUB/AGENTS.md" "$M"; then
  printf '\n@%s\n' "$HUB/AGENTS.md" >> "$M"
  echo "지침 연결 완료: $M 에 한 줄 추가"
fi
