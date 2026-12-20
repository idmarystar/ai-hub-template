#!/usr/bin/env python3
"""ai-hub 장기 메모리 도구. 기록 하나가 노트 하나다.

위치: ~/ai-hub/worklog/ltm/<id>.md  (Obsidian에서 읽고 고칠 수 있다)
노트 형식:
  ---
  id: mem-0001
  date: 2026-12-07
  topic: "배포 절차"
  tags: [ltm]
  source: "worklog/weekly/2026-W50.md"
  status: active
  superseded_by:
  ---
  한 줄 요약
status는 active 또는 retired다. superseded_by는 retired일 때 새 기록 id다.

사용:
  ltm.py add --date 2026-12-08 --topic "주제" --summary "한 줄 요약" --source "worklog/weekly/2026-W50.md" [--tags a,b]
  ltm.py get mem-0001
  ltm.py search 키워드 [키워드 ...] [--all]   # 주제, 요약, 태그, 원본 위치에 모두 포함된 기록
  ltm.py list [--limit N]
  ltm.py index                               # 주제 → id 목차
  ltm.py retire mem-0001 [--by mem-0009]      # 지우지 않고 상태만 바꾼다
"""
import argparse
import json
import re
import sys
from pathlib import Path

LTM_DIR = Path(__file__).resolve().parents[1] / "worklog" / "ltm"
ID_PATTERN = re.compile(r"^mem-(\d{4,})\.md$")
FIELDS = ["id", "date", "topic", "tags", "source", "status", "superseded_by"]


def parse(path):
    text = path.read_text(encoding="utf-8")
    match = re.match(r"^---\n(.*?)\n---\n?(.*)$", text, re.S)
    if not match:
        sys.exit(f"형식 오류: {path}")
    meta = {}
    for line in match.group(1).splitlines():
        key, _, value = line.partition(":")
        value = value.strip()
        meta[key.strip()] = json.loads(value) if value.startswith('"') else value
    tags = meta.get("tags", "").strip("[]")
    meta["tags"] = [t.strip() for t in tags.split(",") if t.strip()]
    meta["summary"] = " ".join(match.group(2).split())
    meta.setdefault("status", "active")
    return meta


def render(m):
    lines = ["---"]
    for key in FIELDS:
        if key == "tags":
            value = "[" + ", ".join(m["tags"]) + "]"
        elif key in ("topic", "source"):
            value = json.dumps(m[key], ensure_ascii=False)  # YAML에서 # 과 : 를 안전하게 쓰려고 따옴표로 감싼다
        else:
            value = m.get(key) or ""
        lines.append(f"{key}: {value}".rstrip())
    lines += ["---", m["summary"], ""]
    return "\n".join(lines)


def load_all():
    LTM_DIR.mkdir(parents=True, exist_ok=True)
    return [parse(p) for p in sorted(LTM_DIR.glob("mem-*.md")) if ID_PATTERN.match(p.name)]


def path_of(mem_id):
    path = LTM_DIR / f"{mem_id}.md"
    if not path.exists():
        sys.exit(f"없음: {mem_id}")
    return path


def fmt(m):
    line = f"{m['id']} | {m['date']} | {m['topic']} | {m['summary']} | {m['source']}"
    if m["status"] != "active":
        line += f" | {m['status']}" + (f" → {m['superseded_by']}" if m.get("superseded_by") else "")
    return line


def main():
    p = argparse.ArgumentParser(description="ai-hub 장기 메모리")
    sub = p.add_subparsers(dest="cmd", required=True)
    a = sub.add_parser("add")
    a.add_argument("--date", required=True)
    a.add_argument("--topic", required=True)
    a.add_argument("--summary", required=True)
    a.add_argument("--source", required=True)
    a.add_argument("--tags", default="", help="쉼표로 구분. ltm 태그는 자동으로 붙는다")
    g = sub.add_parser("get")
    g.add_argument("id")
    s = sub.add_parser("search")
    s.add_argument("keywords", nargs="+")
    s.add_argument("--all", action="store_true", help="retired 기록도 보여준다")
    l = sub.add_parser("list")
    l.add_argument("--limit", type=int, default=50)
    sub.add_parser("index")
    r = sub.add_parser("retire")
    r.add_argument("id")
    r.add_argument("--by")
    args = p.parse_args()

    memories = load_all()
    if args.cmd == "add":
        numbers = [int(ID_PATTERN.match(f"{m['id']}.md").group(1)) for m in memories]
        new_id = f"mem-{max(numbers, default=0) + 1:04d}"
        tags = ["ltm"] + [t.strip() for t in args.tags.split(",") if t.strip() and t.strip() != "ltm"]
        m = {"id": new_id, "date": args.date, "topic": args.topic, "tags": tags,
             "source": args.source, "status": "active", "superseded_by": "", "summary": args.summary}
        (LTM_DIR / f"{new_id}.md").write_text(render(m), encoding="utf-8")
        print(new_id)
    elif args.cmd == "get":
        print(fmt(parse(path_of(args.id))))
    elif args.cmd == "search":
        found = [m for m in memories
                 if (args.all or m["status"] == "active")
                 and all(k.lower() in " ".join([m["topic"], m["summary"], m["source"], *m["tags"]]).lower()
                         for k in args.keywords)]
        for m in found:
            print(fmt(m))
        if not found:
            print("결과 없음")
    elif args.cmd == "list":
        for m in sorted(memories, key=lambda m: m["id"], reverse=True)[: args.limit]:
            print(fmt(m))
    elif args.cmd == "index":
        for m in sorted((m for m in memories if m["status"] == "active"), key=lambda m: (m["topic"], m["id"])):
            print(f"{m['topic']} → {m['id']}")
    elif args.cmd == "retire":
        path = path_of(args.id)
        m = parse(path)
        m["status"] = "retired"
        m["superseded_by"] = args.by or ""
        path.write_text(render(m), encoding="utf-8")
        print(f"retired: {args.id}")


if __name__ == "__main__":
    main()
