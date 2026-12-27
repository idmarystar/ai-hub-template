# ai-hub

특정 PC에 종속되던 AI 작업 환경을 클라우드 저장소(GitHub)로 옮기는 개인용 템플릿. 지침, 메모리, 스킬, 지식 문서, 작업 기록을 Obsidian 볼트 한 곳에 저장하고 Git으로 동기화한다. 저장소를 연결한 컴퓨터라면 장소와 기기에 관계없이 Claude Code, Codex, Hermes Agent가 같은 맥락에서 작업을 이어 갈 수 있다.

> An Obsidian vault used as the shared database for Claude Code, Codex and Hermes Agent, synced through a private GitHub repo so work can continue on any connected computer. (Docs in Korean)

## 왜 만들었나
AI 도구의 지침과 기억은 설치한 컴퓨터에 남는다. 컴퓨터나 도구를 바꾸면 같은 규칙을 다시 적게 된다. 그렇다고 AI가 직접 고치게 두면 어느새 규칙이 바뀌거나 사라진다.

그래서 지침은 한곳에 모으고, AI는 고치고 싶은 내용을 `inbox/`에만 남긴다. 정리 스크립트가 검사해서 통과한 것만 반영한다.

지난 결정도 대화가 끝나면 잊힌다. 그래서 Hermes Agent가 날마다 한 일을 적고, 다시 쓸 결정만 골라 장기 메모리에 남긴다.

## 동작 방식
### 저장과 동기화
```mermaid
flowchart LR
  P[다른 컴퓨터<br/>같은 볼트의 복제본] <--> G[GitHub 비공개 저장소]
  G <-->|Git 동기화| V[(Obsidian 볼트<br/>DB 역할)]
  V --> L[Claude Code, Codex, Hermes Agent]
  U[사용자] <-->|Obsidian에서 조회, 수정| V
```

별도 DB 서버 없이 폴더 하나를 Obsidian 볼트이자 Git 저장소로 쓴다. 데이터는 모두 Markdown 파일이고 변경 이력은 Git에 남는다.

- **장기 메모리:** 노트 하나에 사실 하나를 적고 날짜, 주제, 태그, 원본 위치, 상태를 속성으로 둔다.
- **사용자:** Obsidian에서 노트를 고치고 Dataview 표로 조회한다.
- **에이전트:** 같은 Markdown 파일을 읽는다. 공통 형식인 `AGENTS.md`와 `SKILL.md`를 쓰므로 도구마다 규칙을 다시 적지 않는다.

### 기록을 찾을 때
```mermaid
flowchart LR
  N[Markdown 기록] -->|제목 단위로 나눔| E[임베딩 모델]
  E --> D[(SQLite 색인)]
  Q[질문] --> E2[같은 모델] --> D
  D -->|뜻이 가까운 조각과 파일 위치| A[에이전트가 읽고 답함]
```

장기 메모리의 키워드 검색(`ltm.py`)은 적힌 단어를 알아야 찾는다. 의미 검색(`rag.py`)은 표현이 달라도 뜻이 가까운 기록을 찾는다. RAG 구조에서 검색까지만 맡고, 답은 부른 에이전트가 찾은 기록을 근거로 쓴다.

- **로컬 처리:** 공개 모델 [multilingual-e5-small](https://huggingface.co/intfloat/multilingual-e5-small)을 이 컴퓨터에서 돌린다. 검색할 때 기록을 밖으로 보내지 않는다. 다만 결과를 읽는 에이전트는 자기 모델 서버로 보낸다.
- **색인:** SQLite 파일 하나에 저장하고 바뀐 파일만 다시 넣는다. Git에는 올리지 않고 컴퓨터마다 만든다.
- **제외:** `.ragignore` 파일을 둔 폴더, 숨김 파일, 키처럼 보이는 값이 든 파일은 색인하지 않는다.
- **한계:** 답이 없어도 가장 가까운 기록을 돌려준다. 에이전트가 읽고 판단한다.

가상 기록 22개와 질문 20개로 비교한 결과다. 정답 파일이 5위 안에 든 질문 수를 셌다. `rag.py eval`로 다시 잴 수 있다.

| 질문 | 키워드 검색 | 의미 검색 |
| --- | --- | --- |
| 기록과 단어가 겹치는 질문 6개 | 6 | 6 |
| 다르게 표현한 질문 14개 | 1 | 12 |

키워드 검색은 질문의 단어가 그대로 든 기록만 센 단순한 방식이다. 기록 수가 적어 실제 기록에서의 정확도를 뜻하지는 않는다. "사이트가 다운되면 누가 알려?"처럼 의미 검색이 놓친 질문도 있다.

### 지침을 고칠 때
```mermaid
flowchart LR
  U[사용자의 지시] --> I[inbox]
  A[AI의 제안] --> I
  I --> R[AI가 정리]
  R --> C{스크립트가 검사}
  C -->|통과| S[지침, 기억, 스킬에 반영]
  C -->|실패| B[별도 브랜치에 보관]
  R -->|애매함, 충돌| Q[확인 필요로 남김]
  S --> L[모든 AI가 읽음]
```

정리할 때는 AI가 새로 추가한 줄만 받는다. 기존 줄을 지우거나 고쳤을 때, 다른 파일을 건드렸을 때, 실행이 오류로 끝났을 때는 반영하지 않고 별도 브랜치에 남긴다. 어디까지 바뀌었는지만 보기 때문에 내용이 맞는지는 결과 기록을 직접 읽어야 한다.

기존 규칙을 바꾸자는 제안은 "확인 필요"로 남는다. 직접 보고 고치면 된다.

### 기억을 쌓을 때
```mermaid
flowchart LR
  G[git commit] --> D
  T[Hermes 대화] --> D[일일 기록<br/>매일 08:30]
  D --> W[주간 요약<br/>월요일 08:45]
  W --> M[장기 메모리 노트]
  M --> X[Hermes 메모리에는 목차만]
  X -->|필요할 때 조회| M
```

기록과 정리는 Hermes Agent가 예약 작업으로 한다. Hermes의 자체 메모리는 길이 제한이 있어서 주제와 노트 번호만 두고, 내용은 필요할 때 찾아 읽는다. 결정이 바뀌면 옛 노트를 지우지 않고 새 노트와 잇는다. 자세한 구조는 [hermes/](hermes/README.md)에 있다.

## 시작하기
macOS나 Linux에서 git, python3, Claude Code가 필요하다. Codex와 Hermes Agent는 없어도 된다.

1. 이 페이지에서 **Use this template → Create a new repository**를 누르고 **Private**을 고른다.
   Fork하면 내 저장소도 공개되니, Fork는 Pull Request를 보낼 때만 쓴다.
2. 홈 폴더 바로 아래에 `ai-hub`라는 이름으로 받는다.
   ```bash
   git clone <내 저장소 주소> ~/ai-hub
   ```
3. 연결한다. 기존 스킬과 지침은 옮기거나 지우지 않는다.
   ```bash
   bash ~/ai-hub/scripts/setup.sh
   ```
4. `memory/profile.md`와 `memory/preferences.md`를 내 정보로 고친다.
5. Obsidian에서 **보관함 폴더 열기**로 `~/ai-hub`를 연다. `worklog/ltm.md`의 표를 보려면 Dataview 플러그인을 설치한다. Obsidian이 없어도 에이전트는 그대로 동작한다.
6. 작업 기록을 자동으로 남기려면 [Hermes Agent를 연결한다](hermes/README.md#켜기).
7. 의미 검색을 쓰려면 모델을 받는다. Python 3.12 이상과 디스크 약 650MB가 필요하고 `.rag/`에만 저장된다. 받지 않아도 나머지 기능은 그대로 쓸 수 있다.
   ```bash
   python3 ~/ai-hub/scripts/rag.py setup
   ```

다른 컴퓨터에서도 쓰려면 그 컴퓨터에서 2번과 3번을 하고, 작업 전후에 `sync.sh`를 실행한다. inbox 정리와 Hermes 예약 작업은 한 대에서만 켠다.

## 사용하기
| 할 일 | 방법 |
| --- | --- |
| 규칙 추가 | AI에게 "커밋 메시지는 한국어로. 공용 지침으로 올려줘"라고 말한다 |
| inbox 정리 | `bash ~/ai-hub/scripts/review-inbox.sh` |
| 매일 오전 9시에 정리 | `bash ~/ai-hub/scripts/schedule.sh on` (끄기: `off`) |
| 정리 되돌리기 | 정리 끝에 나오는 `git revert` 명령을 실행한다 |
| 매일 작업 기록, 매주 요약 | `bash ~/ai-hub/hermes/setup.sh on` (끄기: `off`) |
| 작업 기록을 바로 만들기 | AI에게 "어제 일일 기록 만들어줘", "지난주 요약해줘"라고 말한다 |
| 지난 결정 찾기 | `python3 ~/ai-hub/scripts/ltm.py search <키워드>` |
| 뜻으로 기록 찾기 | `python3 ~/ai-hub/scripts/rag.py search "<질문>"` (처음 한 번 `rag.py setup`) |
| 스킬 추가 | `skills/<이름>/SKILL.md`를 만들고 `bash ~/ai-hub/scripts/link.sh` |
| 여러 컴퓨터 맞추기 | `bash ~/ai-hub/scripts/sync.sh` (GitHub 비공개 저장소만) |
| 연결 해제 | `bash ~/ai-hub/scripts/unlink.sh` |

inbox를 정리할 때마다 Claude 사용량이 든다. inbox가 비어 있으면 실행하지 않는다. Hermes 예약 작업은 Hermes에 연결한 모델의 사용량이 든다. 제안과 정리 결과가 어떻게 생겼는지는 [examples/](examples/README.md)에 있다.

## 폴더 구조
| 위치 | 용도 |
| --- | --- |
| `AGENTS.md` | 모든 에이전트가 읽는 공용 지침 |
| `memory/` | 나에 대한 사실, 선호, 프로젝트 맥락 |
| `skills/` | 반복하는 작업 절차 |
| `knowledge/` | 주제별 지식 |
| `inbox/` | 지시, 제안, 정리 결과 |
| `worklog/` | 일일 기록, 주간 요약, 장기 메모리 |
| `hermes/` | Hermes Agent 연결과 예약 작업 |
| `scripts/` | 설치, 정리, 동기화 도구 |
| `tests/` | 스크립트 검사, 의미 검색 비교용 가상 기록 |
| `.rag/` | 의미 검색 모델과 색인 (Git 제외) |

## 주의
- API 키는 이 폴더에 두지 않는다. commit 전에 키처럼 보이는 값을 막긴 하지만 전부 잡지는 못한다.
- 저장소가 공개 상태이면 `sync.sh`는 올리지 않는다.
- 일일 기록은 git commit과 Hermes 대화를 보고 만든다. Claude Code나 Codex와 나눈 대화는 들어가지 않는다.
- Hermes와 나눈 대화가 기록에 요약되어 남는다. 저장소는 꼭 비공개로 둔다.

## 테스트
```bash
bash tests/run.sh
```
임시 폴더에서 돌아가고 AI 사용량은 들지 않는다.

## 라이선스
[MIT](LICENSE)
