#!/usr/bin/env python3
"""ai-hub 의미 검색. 질문과 뜻이 가까운 기록을 찾아 파일 위치와 함께 보여 준다.

답은 만들지 않는다. 이 명령을 부른 AI가 결과를 읽고 답한다.
원본은 Markdown 파일이고 색인(.rag/index.db)은 언제든 다시 만들 수 있다. 모든 계산은 이 컴퓨터에서 한다.

사용:
  rag.py setup                      # 처음 한 번. 임베딩 모델을 .rag/에 받는다 (디스크 약 650MB)
  rag.py search "질문" [--top 5]     # 바뀐 파일만 다시 색인한 뒤 찾는다
  rag.py index                      # 색인만 맞춘다
  rag.py eval                       # tests/rag의 가상 기록으로 키워드 검색과 비교한다
"""
import argparse
import hashlib
import json
import os
import re
import shlex
import sqlite3
import subprocess
import sys
import tempfile
import urllib.request
from array import array
from pathlib import Path

HUB = Path(__file__).resolve().parents[1]
RAG = HUB / ".rag"
FOLDERS = ["knowledge", "memory", "worklog"]
SKIP_MARK = ".ragignore"  # 이 파일이 있는 폴더는 아래까지 색인하지 않는다
MAX_CHARS = 800           # 모델이 한 번에 읽는 길이(512토큰)를 넘지 않게 나누는 기준
SECRET = re.compile(
    r"sk-[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|AKIA[0-9A-Z]{16}"
    r"|AIza[0-9A-Za-z_-]{30,}|xox[abprs]-[A-Za-z0-9-]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY-----"
    r"|(?:api[_-]?key|secret|token|password|비밀번호)[\"']?\s*[:=]\s*[\"']?[^\s\"']{12,}", re.I)

MODEL = "intfloat/multilingual-e5-small"
REVISION = "614241f622f53c4eeff9890bdc4f31cfecc418b3"
MODEL_FILES = {  # 받은 파일이 바뀌지 않았는지 SHA-256으로 확인한다
    "onnx/model.onnx": "ca456c06b3a9505ddfd9131408916dd79290368331e7d76bb621f1cba6bc8665",
    "onnx/tokenizer.json": "0b44a9d7b51c3c62626640cda0e2c2f70fdacdc25bbbd68038369d14ebdf4c39",
}
PACKAGES = ["onnxruntime==1.32.0", "tokenizers==1.0.1", "numpy==2.5.5"]


# ---------- 1. 파일을 제목 단위로 나누기 ----------

def split(text, name):
    """(제목 경로, 본문) 목록. 제목이 없으면 파일 이름을 제목으로 쓴다."""
    front = re.match(r"^---\n(.*?)\n---\n?", text, re.S)
    base = [name]
    if front:
        text = text[front.end():]
        if re.search(r"^status:\s*retired\s*$", front.group(1), re.M):
            return []  # 교체된 장기 메모리는 찾지 않는다
        topic = re.search(r'^topic:\s*"?(.*?)"?\s*$', front.group(1), re.M)
        if topic:
            base = [topic.group(1)]
    text = re.sub(r"^```dataview\w*\n.*?^```[ \t]*$", "", text, flags=re.S | re.M)  # 조회 명령일 뿐 기록이 아니다
    path, body, parts, fenced = {}, [], [], False

    def close():
        content = "\n".join(body).strip()
        if content:
            heading = " > ".join(path[k] for k in sorted(path)) or base[0]
            parts.extend((heading, piece) for piece in cut(content))
        body.clear()

    for line in text.splitlines():
        if line.lstrip().startswith("```"):
            fenced = not fenced
        heading = None if fenced else re.match(r"^(#{1,6})\s+(.+?)\s*$", line)
        if heading:
            close()
            level = len(heading.group(1))
            path = {k: v for k, v in path.items() if k < level}
            path[level] = heading.group(2)
        else:
            body.append(line)
    close()
    return parts


def cut(content):
    pieces, now = [], ""
    for line in content.splitlines():
        while len(line) > MAX_CHARS:
            pieces, now, line = pieces + ([now] if now else []) + [line[:MAX_CHARS]], "", line[MAX_CHARS:]
        if now and len(now) + len(line) + 1 > MAX_CHARS:
            pieces, now = pieces + [now], line
        else:
            now = f"{now}\n{line}" if now else line
    return [p.strip() for p in pieces + [now] if p.strip()]


def readable(hub):
    """색인할 파일. 숨김 파일, README, 링크, 비공개 표시 폴더, 비밀 값이 든 파일은 뺀다."""
    found = {}
    for folder in FOLDERS:
        for path in sorted((hub / folder).rglob("*.md")):
            relative = path.relative_to(hub)
            parents = [hub.joinpath(*relative.parts[:i]) for i in range(1, len(relative.parts))]
            if (path.name == "README.md" or any(p.startswith(".") for p in relative.parts)
                    or path.is_symlink() or any(p.is_symlink() or (p / SKIP_MARK).exists() for p in parents)):
                continue
            text = path.read_text(encoding="utf-8", errors="replace")
            if SECRET.search(text):
                print(f"건너뜀(비밀 값처럼 보이는 글이 있음): {relative}", file=sys.stderr)
                continue
            found[relative.as_posix()] = text
    return found


# ---------- 2. 글을 벡터로 바꾸기 ----------

def embed(texts, kind):
    """kind는 query(질문) 또는 passage(기록). 이 모델은 둘을 구분하는 머리말을 붙여 학습했다."""
    texts = [f"{kind}: {t}" for t in texts]
    fake = os.environ.get("HUB_RAG_EMBED")  # 테스트용. 모델 대신 부를 명령
    if fake:
        out = subprocess.run(shlex.split(fake), input=json.dumps(texts), capture_output=True, text=True, check=True)
        return [array("f", v) for v in json.loads(out.stdout)]
    return model_embed(texts)


def model_embed(texts, loaded={}):
    import numpy as np
    if not loaded:
        import onnxruntime
        from tokenizers import Padding, Tokenizer, Truncation
        tokenizer = Tokenizer.from_file(str(RAG / "model/tokenizer.json"))
        tokenizer.truncation = Truncation(512)
        tokenizer.padding = Padding(pad_id=1, pad_token="<pad>")
        tokenizer = tokenizer.compile()
        loaded.update(tokenizer=tokenizer, session=onnxruntime.InferenceSession(
            str(RAG / "model/model.onnx"), providers=["CPUExecutionProvider"]))
    names = {i.name for i in loaded["session"].get_inputs()}
    result = []
    for start in range(0, len(texts), 16):
        batch = loaded["tokenizer"].encode_batch(texts[start:start + 16])
        mask = np.array([list(b.attention_mask) for b in batch], dtype=np.int64)
        ids = np.array([list(b.ids) for b in batch], dtype=np.int64)
        feed = {"input_ids": ids, "attention_mask": mask, "token_type_ids": np.zeros_like(ids)}
        tokens = loaded["session"].run(None, {k: v for k, v in feed.items() if k in names})[0]
        mean = (tokens * mask[..., None]).sum(1) / mask.sum(1, keepdims=True)
        mean /= np.linalg.norm(mean, axis=1, keepdims=True)
        result.extend(array("f", v.astype("float32").tobytes()) for v in mean)
    return result


# ---------- 3. SQLite에 저장하고 가까운 것 찾기 ----------

def open_index(path):
    path.parent.mkdir(parents=True, exist_ok=True)
    db = sqlite3.connect(path)
    version = f"{MODEL}@{REVISION[:8]}/{MAX_CHARS}"
    db.execute("CREATE TABLE IF NOT EXISTS meta(version TEXT)")
    if db.execute("SELECT version FROM meta").fetchone() != (version,):  # 모델이나 나누는 기준이 바뀌면 새로 만든다
        db.executescript("DROP TABLE IF EXISTS files; DROP TABLE IF EXISTS chunks; DELETE FROM meta;"
                         "CREATE TABLE files(path TEXT PRIMARY KEY, hash TEXT);"
                         "CREATE TABLE chunks(path TEXT, heading TEXT, body TEXT, vector BLOB);")
        db.execute("INSERT INTO meta VALUES(?)", (version,))
        db.commit()
    return db


def refresh(db, hub):
    """바뀐 파일만 다시 넣고, 없어졌거나 제외된 파일은 뺀다. (다시 넣은 수, 뺀 수)"""
    now = readable(hub)
    hashes = {p: hashlib.sha256(t.encode()).hexdigest() for p, t in now.items()}
    before = dict(db.execute("SELECT path, hash FROM files"))
    gone = [p for p in before if p not in now]
    changed = [p for p in now if before.get(p) != hashes[p]]
    rows = [(p, h, b) for p in changed for h, b in split(now[p], Path(p).stem)]
    vectors = embed([f"{h}\n{b}" for _, h, b in rows], "passage") if rows else []
    with db:  # 중간에 멈추면 이전 색인이 그대로 남는다
        for p in gone + changed:
            db.execute("DELETE FROM files WHERE path = ?", (p,))
            db.execute("DELETE FROM chunks WHERE path = ?", (p,))
        db.executemany("INSERT INTO files VALUES(?, ?)", [(p, hashes[p]) for p in changed])
        db.executemany("INSERT INTO chunks VALUES(?, ?, ?, ?)",
                       [(*row, v.tobytes()) for row, v in zip(rows, vectors)])
    return len(changed), len(gone)


def nearest(db, question):
    """질문 벡터와 모든 조각의 코사인 유사도를 계산해 높은 순서로 돌려준다."""
    q = embed([question], "query")[0]
    scored = []
    for path, heading, body, blob in db.execute("SELECT path, heading, body, vector FROM chunks"):
        scored.append((sum(a * b for a, b in zip(q, array("f", blob))), path, heading, body))
    return sorted(scored, key=lambda row: -row[0])


def by_keyword(db, question):
    """비교용. 질문의 단어가 몇 개 들어 있는지만 센다."""
    words = re.findall(r"\w+", question.lower())
    scored = [(sum(w in f"{h}\n{b}".lower() for w in words), p, h, b)
              for p, h, b in db.execute("SELECT path, heading, body FROM chunks")]
    return sorted((row for row in scored if row[0]), key=lambda row: -row[0])


# ---------- 명령 ----------

def setup():
    venv = RAG / "venv"
    print("준비합니다. 패키지와 모델을 .rag/에 받습니다 (디스크 약 650MB).")
    subprocess.run([sys.executable, "-m", "venv", str(venv)], check=True)
    subprocess.run([str(venv / "bin/python"), "-m", "pip", "install", "-q", "--only-binary=:all:", *PACKAGES], check=True)
    (RAG / "model").mkdir(exist_ok=True)
    for name, want in MODEL_FILES.items():
        target = RAG / "model" / Path(name).name
        if not target.exists():
            part = target.with_suffix(".part")
            urllib.request.urlretrieve(f"https://huggingface.co/{MODEL}/resolve/{REVISION}/{name}", part)
            with part.open("rb") as f:
                got = hashlib.file_digest(f, "sha256").hexdigest()
            if got != want:
                sys.exit(f"받은 파일이 예상과 다릅니다: {name}")
            part.rename(target)
    print("준비를 마쳤습니다.")


def need_model():
    """모델을 쓰는 명령이면 .rag/venv의 Python으로 다시 실행한다."""
    if os.environ.get("HUB_RAG_EMBED"):
        return
    python = RAG / "venv/bin/python"
    if not python.exists() or not all((RAG / "model" / Path(n).name).exists() for n in MODEL_FILES):
        sys.exit("의미 검색이 아직 준비되지 않았습니다. 먼저 실행하세요: python3 ~/ai-hub/scripts/rag.py setup\n"
                 "키워드 검색은 그대로 쓸 수 있습니다: python3 ~/ai-hub/scripts/ltm.py search <키워드>")
    if Path(sys.prefix).resolve() != (RAG / "venv").resolve():
        os.execv(python, [str(python), *sys.argv])


def evaluate():
    folder = HUB / "tests/rag"
    questions = [line.split("\t") for line in (folder / "questions.tsv").read_text(encoding="utf-8").splitlines()]
    with tempfile.TemporaryDirectory() as temp:
        db = open_index(Path(temp) / "index.db")
        refresh(db, folder / "vault")
        files, chunks = (db.execute(f"SELECT count(*) FROM {t}").fetchone()[0] for t in ("files", "chunks"))
        print(f"기록 {files}개, 조각 {chunks}개, 질문 {len(questions)}개")
        ranks = {}
        for kind, question, answer in questions:
            line = []
            for name, search in (("키워드", by_keyword), ("의미", nearest)):
                paths = list(dict.fromkeys(row[1] for row in search(db, question)))
                rank = paths.index(answer) + 1 if answer in paths else None
                ranks.setdefault((name, kind), []).append(rank)
                line.append(f"{name} {rank or '없음'}")
            print(f"  [{kind}] {question} → {', '.join(line)}")
        db.close()
    label = {"overlap": "단어가 겹치는 질문", "paraphrase": "다르게 표현한 질문"}
    for (name, kind), found in ranks.items():
        hit = lambda k: sum(r is not None and r <= k for r in found)
        print(f"{name} 검색, {label[kind]}: 1위 {hit(1)}/{len(found)}, 5위 안 {hit(5)}/{len(found)}")


def main():
    p = argparse.ArgumentParser(description="ai-hub 의미 검색")
    sub = p.add_subparsers(dest="cmd", required=True)
    sub.add_parser("setup")
    sub.add_parser("index")
    sub.add_parser("eval")
    s = sub.add_parser("search")
    s.add_argument("question")
    s.add_argument("--top", type=int, default=5)
    args = p.parse_args()
    if args.cmd == "setup":
        return setup()
    need_model()
    if args.cmd == "eval":
        return evaluate()
    db = open_index(RAG / "index.db")
    changed, gone = refresh(db, HUB)
    if args.cmd == "index":
        print(f"다시 색인 {changed}개, 제거 {gone}개")
        return
    rows = nearest(db, args.question)[: args.top]
    for score, path, heading, body in rows:
        print(f"[{score:.3f}] {path} | {heading}\n{body}\n")
    if not rows:
        print("결과 없음")


if __name__ == "__main__":
    main()
