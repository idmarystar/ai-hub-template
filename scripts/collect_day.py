#!/usr/bin/env python3
"""하루치 작업 재료를 모은다. worklog-daily 스킬이 읽는 입력이다.

사용: collect_day.py [YYYY-MM-DD]   # 생략하면 어제
ai-hub와 worklog/repos.txt에 적은 저장소의 commit 목록을 출력한다.
Hermes Agent가 설치되어 있으면 그날의 대화도 함께 출력한다.
"""
import datetime as dt
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HUB = Path(__file__).resolve().parents[1]
MAX_FILES = 12  # commit 하나에서 보여 줄 최대 파일 수. 자세한 내용은 git show로 본다
MAX_MSG = 600   # 대화 메시지 하나에서 보여 줄 최대 글자 수
AUTO = ("cron", "oneshot", "tool")  # 기록 작업 자신과 자동 실행은 대화에서 뺀다


def repos():
    listed = HUB / "worklog" / "repos.txt"
    lines = listed.read_text(encoding="utf-8").splitlines() if listed.exists() else []
    return [HUB] + [Path(l.strip()).expanduser() for l in lines if l.strip() and not l.startswith("#")]


def commits(repo, day):
    r = subprocess.run(
        ["git", "-C", str(repo), "-c", "core.quotepath=false", "log",
         f"--since={day} 00:00:00", f"--until={day} 23:59:59", "--reverse",
         "--date=format:%H:%M", "--pretty=format:@@%h|%ad|%s", "--name-status"],
        capture_output=True, text=True)
    if r.returncode != 0:
        return [f"읽지 못함: {r.stderr.strip()[:200]}"]
    out = []
    for block in r.stdout.split("\n@@"):
        rows = [l for l in block.removeprefix("@@").splitlines() if l.strip()]
        if not rows:
            continue
        sha, time, subject = rows[0].split("|", 2)
        out.append(f"- {time} `{sha}` {subject}")
        files = rows[1:]
        out += ["  - " + f.replace("\t", " ") for f in files[:MAX_FILES]]
        if len(files) > MAX_FILES:
            out.append(f"  - 외 {len(files) - MAX_FILES}개 파일")
    return out or ["없음"]


def local_date(value):
    """epoch 초나 ISO 문자열을 이 컴퓨터 시간대의 날짜로 바꾼다."""
    try:
        if isinstance(value, (int, float)):
            return dt.datetime.fromtimestamp(value).date()
        return dt.datetime.fromisoformat(value.replace("Z", "+00:00")).astimezone().date()
    except (AttributeError, ValueError, OverflowError, OSError):
        return None


def text_of(content):
    if isinstance(content, list):
        content = " ".join(c.get("text") or "" for c in content if isinstance(c, dict))
    return " ".join(content.split()) if isinstance(content, str) else ""


def talks(hermes, day):
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "sessions.jsonl"
        r = subprocess.run([hermes, "sessions", "export", str(path), "--redact"], capture_output=True, text=True)
        if r.returncode != 0:
            return [f"읽지 못함: {(r.stderr or r.stdout).strip()[:200]}"]
        lines = path.read_text(encoding="utf-8").split("\n") if path.exists() else []
    out = []
    for s in map(json.loads, filter(str.strip, lines)):
        if s.get("source") in AUTO:
            continue
        said = []
        for m in s.get("messages") or []:
            text = text_of(m.get("content"))
            when = local_date(m.get("timestamp") or s.get("started_at"))
            if m.get("role") in ("user", "assistant") and text and when == day:
                said.append(f"  - {m['role']}: {text[:MAX_MSG]}")
        if said:
            out += [f"- {s.get('title') or s.get('id')} ({s.get('source')})"] + said
    return out or ["없음"]


def main():
    day = dt.date.fromisoformat(sys.argv[1]) if len(sys.argv) > 1 else dt.date.today() - dt.timedelta(days=1)
    print(f"# 작업 재료 {day}")
    for repo in repos():
        print(f"\n## {repo.name}\n\n" + "\n".join(commits(repo, day)))
    hermes = shutil.which("hermes") or shutil.which(str(Path.home() / ".local/bin/hermes"))
    if hermes:
        print("\n## Hermes 대화\n\n" + "\n".join(talks(hermes, day)))


if __name__ == "__main__":
    main()
