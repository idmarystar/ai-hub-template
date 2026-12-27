#!/bin/bash
# 임시 홈 폴더에서 설치, 정리, Hermes 연결, 연결 해제, 공개 저장소 차단을 검사한다.
# 실제 설정과 AI 사용량은 건드리지 않는다. 임시 폴더는 지우지 않고 위치를 알려 준다.
set -uo pipefail
SRC="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com GIT_CONFIG_GLOBAL=/dev/null
pass=0; fail=0
ok() { if eval "$2"; then pass=$((pass+1)); echo "통과: $1"; else fail=$((fail+1)); echo "실패: $1"; fi; }

fresh() {   # 새 홈 폴더에 템플릿을 복사하고 첫 commit을 만든다
  export HOME="$TMP/$1"; HUB="$HOME/ai-hub"; mkdir -p "$HUB"
  (cd "$SRC" && tar --exclude ./.git --exclude ./.rag -cf - .) | (cd "$HUB" && tar -xf -)
  cd "$HUB" || exit 1
  git init -q -b main; git add -A; git commit -q -m init
}
fake() {    # 가짜 AI: 받은 인자를 저장하고 $1의 명령을 실행한다. $R은 결과 기록 경로
  {
    echo '#!/bin/bash'
    echo 'printf "%s\n" "$@" > "$HOME/args"'
    echo 'R="$(printf "%s" "$2" | grep -oE "inbox/reports/[0-9-]+\.md" | head -1)"'
    echo "$1"
  } > "$HOME/fake"
  chmod +x "$HOME/fake"; export HUB_CLAUDE_BIN="$HOME/fake"
}

fresh install
mkdir -p "$HOME/.claude/skills/worklog-daily" "$HOME/.codex"
echo mine > "$HOME/.claude/skills/worklog-daily/SKILL.md"
echo "내 지침" > "$HOME/.claude/CLAUDE.md"; echo "codex 지침" > "$HOME/.codex/AGENTS.md"
bash scripts/setup.sh >/dev/null; bash scripts/setup.sh >/dev/null
ok "새 스킬 연결" '[ -f "$HOME/.claude/skills/ltm-lookup/SKILL.md" ] && [ -f "$HOME/.agents/skills/ltm-lookup/SKILL.md" ]'
ok "기존 스킬 보존" '[ "$(cat "$HOME/.claude/skills/worklog-daily/SKILL.md")" = mine ]'
ok "기존 Codex 지침 보존" '[ "$(cat "$HOME/.codex/AGENTS.md")" = "codex 지침" ]'
ok "Claude 지침은 한 줄만 추가" 'grep -q "내 지침" "$HOME/.claude/CLAUDE.md" && [ "$(grep -c "@$HUB/AGENTS.md" "$HOME/.claude/CLAUDE.md")" = 1 ]'
bash scripts/unlink.sh >/dev/null
ok "연결 해제" '[ ! -e "$HOME/.claude/skills/ltm-lookup" ] && [ "$(cat "$HOME/.claude/CLAUDE.md")" = "내 지침" ] && [ -f "$HOME/.claude/skills/worklog-daily/SKILL.md" ]'
printf 'key = sk-%s\n' "$(printf 'a%.0s' $(seq 30))" > memory/key.md; git add -A
ok "비밀 값 commit 막기" '! git commit -q -m x >/dev/null 2>&1'

fresh empty; fake 'touch "$HOME/called"'
bash scripts/review-inbox.sh >/dev/null
ok "빈 inbox면 AI를 부르지 않음" '[ ! -e "$HOME/called" ]'

fresh merge
printf '작성: Claude\n' > "inbox/directives/2026-01-05-한글 이름.md"; printf '작성: Codex\n' > inbox/2026-01-05-weak.md
fake 'echo "- commit 메시지는 한국어로 쓴다." >> AGENTS.md; mkdir -p skills/new; echo "# new" > skills/new/SKILL.md; echo "작성: Claude" > "$R"; printf "inbox/directives/2026-01-05-한글 이름.md\nREADME.md\n" > inbox/.done'
bash scripts/review-inbox.sh >/dev/null
ok "통과한 변경 반영" 'grep -q "한국어로 쓴다" AGENTS.md && [ -z "$(git status --porcelain)" ]'
ok "처리한 파일만 보관" '[ -n "$(find inbox/archive -name "*이름.md")" ] && [ ! -e "inbox/directives/2026-01-05-한글 이름.md" ] && [ -f inbox/2026-01-05-weak.md ] && [ -f README.md ]'
ok "새 스킬 자동 연결" '[ -f "$HOME/.claude/skills/new/SKILL.md" ]'
ok "AI에게 명령 실행 도구를 주지 않음" 'grep -qx "Read,Glob,Grep,Edit,Write" "$HOME/args" && ! grep -q "^Bash" "$HOME/args"'

blocked() { # $1 이름, $2 가짜 AI 동작, $3 임시 폴더 이름
  fresh "$3"; printf '작성: AI\n' > inbox/a.md; fake "$2"
  before="$(cat AGENTS.md scripts/*.sh | shasum)"
  bash scripts/review-inbox.sh >/dev/null 2>&1; code=$?
  ok "$1" '[ $code -ne 0 ] && [ "$before" = "$(cat AGENTS.md scripts/*.sh | shasum)" ] && [ -f inbox/a.md ] && [ -f memory/profile.md ] && [ "$(git symbolic-ref --short HEAD)" = main ] && git branch | grep -q review/ && [ -z "$(git status --porcelain)" ] && [ ! -e .review.lock ]'
}
blocked "기존 줄 삭제 막기" 'sed "1d" AGENTS.md > t && mv t AGENTS.md; echo r > "$R"; echo inbox/a.md > inbox/.done' b1
blocked "스크립트 수정 막기" 'echo "# x" >> scripts/sync.sh; echo r > "$R"' b2
blocked "파일 삭제 막기" 'rm memory/profile.md; echo r > "$R"' b3
blocked "결과 기록 없으면 막기" 'echo "- 새 규칙" >> AGENTS.md' b4
blocked "AI 오류면 막기" 'echo "- 새 규칙" >> AGENTS.md; echo r > "$R"; exit 1' b5

fresh ltm
a="$(python3 scripts/ltm.py add --date 2026-01-05 --topic 배포 --summary "금요일에는 배포하지 않는다" --source worklog/weekly/2026-W02.md)"
b="$(python3 scripts/ltm.py add --date 2026-01-12 --topic 배포 --summary "금요일 오전까지 배포한다" --source worklog/weekly/2026-W03.md)"
python3 scripts/ltm.py retire "$a" --by "$b" >/dev/null
ok "장기 메모리 교체" '[ "$(python3 scripts/ltm.py search 배포 | wc -l | tr -d " ")" = 1 ] && python3 scripts/ltm.py search 배포 --all | grep -q "retired → $b"'
ok "하루 작업 모으기" 'python3 scripts/collect_day.py "$(date +%F)" | grep -q " init$"'

fresh rag
cat > "$HOME/embed" <<'FAKE'
#!/usr/bin/env python3
# 가짜 모델: 두 글자씩 끊어 센 값을 벡터로 쓴다. 부른 횟수도 남긴다.
import json, math, os, sys, zlib
texts, out = json.load(sys.stdin), []
open(os.environ["HOME"] + "/embedded", "a").write("".join(t.replace("\n", " ") + "\n" for t in texts))
for t in texts:
    v = [0.0] * 64
    for i in range(len(t) - 1): v[zlib.crc32(t[i:i + 2].encode()) % 64] += 1
    n = math.sqrt(sum(x * x for x in v)) or 1
    out.append([x / n for x in v])
print(json.dumps(out))
FAKE
rag() { HUB_RAG_EMBED="python3 $HOME/embed" python3 scripts/rag.py "$@" 2>"$HOME/err"; }
mkdir -p knowledge/private
printf '# 배포\n## 시간\n화요일 오전에 올린다.\n## 롤백\n이전 버전으로 돌린다.\n' > knowledge/deploy.md
printf '# 회의\n25분으로 잡는다.\n' > knowledge/meeting.md
printf '# 비밀\n비공개 폴더 내용\n' > knowledge/private/a.md; touch knowledge/private/.ragignore
printf '# 열쇠\nkey sk-%s\n' "$(printf 'a%.0s' $(seq 30))" > knowledge/key.md
printf 'API_KEY=숨김파일내용\n' > knowledge/.env; printf '# 숨김\n숨김파일내용\n' > knowledge/.hidden.md
old="$(python3 scripts/ltm.py add --date 2026-01-05 --topic 옛규칙 --summary "교체된 내용" --source x)"; python3 scripts/ltm.py retire "$old" >/dev/null
ok "제목 단위로 찾고 파일 위치를 알려 줌" 'rag search "이전 버전으로 돌린다" --top 1 | grep -q "knowledge/deploy.md | 배포 > 롤백"'
ok "비공개 폴더, 비밀 값, 숨김 파일, 교체된 기록은 색인하지 않음" '! grep -qE "비공개 폴더 내용|sk-a|숨김파일내용|교체된 내용" "$HOME/embedded" && ! grep -qE "sk-a|비공개 폴더 내용" .rag/index.db'
ok "건너뛴 파일은 값 없이 이름만 알림" 'rag index >/dev/null; grep -q "knowledge/key.md" "$HOME/err" && ! grep -q "sk-a" "$HOME/err"'
python3 scripts/ltm.py add --date 2026-01-06 --topic 지도 --summary "기본 지도를 쓴다" --source x >/dev/null
printf '# 표\n설명 글\n```dataview\nTABLE 조회명령\n```\n표 뒤의 글\n' > worklog/table.md
ok "제목 없는 메모리 노트는 주제로 찾음" 'rag search "기본 지도를 쓴다" --top 1 | grep -q "worklog/ltm/mem-0002.md | 지도" && ! grep -q "superseded_by" "$HOME/embedded"'
ok "Dataview 조회 코드는 빼고 앞뒤 글만 색인" 'grep -q "설명 글.*표 뒤의 글" "$HOME/embedded" && ! grep -q "조회명령" "$HOME/embedded"'
ok "바뀐 것이 없으면 다시 색인하지 않음" '[ "$(rag index)" = "다시 색인 0개, 제거 0개" ]'
printf '# 회의\n40분으로 잡는다.\n' > knowledge/meeting.md; mv knowledge/deploy.md "$HOME/"
ok "바뀐 파일만 다시 색인, 없어진 파일 제거" '[ "$(rag index)" = "다시 색인 1개, 제거 1개" ] && ! rag search 배포 --top 50 | grep -q deploy.md && rag search 회의 --top 50 | grep -q 40분'
printf 'token sk-%s\n' "$(printf 'b%.0s' $(seq 30))" >> knowledge/meeting.md
ok "나중에 비밀 값이 들어간 파일은 색인에서 제거" '[ "$(rag index)" = "다시 색인 0개, 제거 1개" ]'
ok "색인은 git에 올라가지 않음" '[ -f .rag/index.db ] && ! git status --porcelain | grep -q "\.rag"'
ok "모델이 없으면 준비 방법을 알림" '! python3 scripts/rag.py search 배포 >"$HOME/out" 2>&1 && grep -q "rag.py setup" "$HOME/out"'

fresh hermes; mkdir -p "$HOME/.local/bin"
cat > "$HOME/.local/bin/hermes" <<'FAKE'
#!/usr/bin/env python3
import json, os, sys, time
home, a = os.environ["HOME"], sys.argv[1:]
def load(name, default):
    p = f"{home}/{name}"
    return json.load(open(p)) if os.path.exists(p) else default
def save(name, value):
    json.dump(value, open(f"{home}/{name}", "w"), ensure_ascii=False)
def session(title, source, *said):
    return {"title": title, "source": source, "messages": [{"role": "user", "content": c, "timestamp": t} for c, t in said]}
jobs, now = load("jobs", {}), time.time()
if a[:2] == ["config", "get"]: print(json.dumps(load("dirs", [])))
elif a[:2] == ["config", "set"]: save("dirs", json.loads(a[3]))
elif a[:2] == ["cron", "list"]: print("\n".join(jobs))
elif a[:2] == ["cron", "create"]: jobs[a[a.index("--name") + 1]] = a[2:]; save("jobs", jobs)
elif a[:2] == ["cron", "remove"]: del jobs[a[2]]; save("jobs", jobs)
elif a[:2] == ["sessions", "export"]:
    with open(a[2], "w") as f:
        for s in (session("배포 상의", "cli", ("오늘 한 말", now), ("사흘 전 말", now - 3 * 86400)), session("자동", "cron", ("예약 작업 말", now))):
            f.write(json.dumps(s, ensure_ascii=False) + "\n")
else: sys.exit(2)
FAKE
chmod +x "$HOME/.local/bin/hermes"; echo '["/other/skills"]' > "$HOME/dirs"
bash hermes/setup.sh on >/dev/null; bash hermes/setup.sh on >/dev/null
check_jobs='import json,sys; j=json.load(open(sys.argv[1])); assert sorted((v[0],n) for n,v in j.items())==[("30 8 * * *","worklog-daily"),("45 8 * * 1","worklog-weekly")] and all(sys.argv[2] in v for v in j.values())'
ok "Hermes 스킬 폴더 추가, 기존 폴더 보존" '[ "$(cat "$HOME/dirs")" = "[\"/other/skills\", \"$HUB/skills\"]" ]'
ok "Hermes 예약 작업 두 개 등록" 'python3 -c "$check_jobs" "$HOME/jobs" "$HUB"'
day="$(python3 scripts/collect_day.py "$(date +%F)")"
ok "그날의 Hermes 대화만 모으기" 'printf "%s" "$day" | grep -q "오늘 한 말" && ! printf "%s" "$day" | grep -qE "사흘 전 말|예약 작업 말"'
bash hermes/setup.sh off >/dev/null
ok "Hermes 연결 해제" '[ "$(cat "$HOME/dirs")" = "[\"/other/skills\"]" ] && [ "$(cat "$HOME/jobs")" = "{}" ]'

fresh sync
git init -q --bare "$HOME/remote/me/hub.git"; git remote add origin "$HOME/remote/me/hub.git"; mkdir "$HOME/bin"
refuse() {  # 저장소 주소가 $2로 응답할 때 올리지 않고 멈추는지 본다
  printf '#!/bin/bash\nprintf %s\n' "$2" > "$HOME/bin/curl"; chmod +x "$HOME/bin/curl"
  out="$(PATH="$HOME/bin:$PATH" bash scripts/sync.sh 2>&1)"; code=$?; want="$3"
  ok "$1" '[ $code -ne 0 ] && printf "%s" "$out" | grep -q "$want" && [ -z "$(git ls-remote origin)" ]'
}
refuse "공개 저장소에는 올리지 않음" 200 "공개 저장소"
refuse "비공개인지 확인하지 못하면 멈춤" 000 "확인하지 못했습니다"

echo; echo "통과 $pass, 실패 $fail (임시 폴더: $TMP)"; [ "$fail" -eq 0 ]
