# ai-hub

Claude Code와 Codex가 같은 지침, 스킬, 기억을 쓰게 해주는 개인용 저장소 템플릿.

> One repo for the instructions, skills and memory that Claude Code and Codex share. (Docs in Korean)

## 왜 만들었나
AI 도구를 두 개 쓰면 같은 규칙을 두 번 적게 된다. 그렇다고 AI가 직접 고치게 두면 어느새 규칙이 바뀌거나 사라진다.

그래서 지침은 한곳에 모으고, AI는 고치고 싶은 내용을 `inbox/`에만 남긴다. 정리 스크립트가 검사해서 통과한 것만 반영한다.

## 동작 방식
```mermaid
flowchart LR
  U[사용자의 지시] --> I[inbox]
  A[AI의 제안] --> I
  I --> R[AI가 정리]
  R --> C{스크립트가 검사}
  C -->|통과| S[지침, 기억, 스킬에 반영]
  C -->|실패| B[별도 브랜치에 보관]
  R -->|애매함, 충돌| Q[확인 필요로 남김]
  S --> L[Claude Code와 Codex가 읽음]
```

정리할 때는 AI가 새로 추가한 줄만 받는다. 기존 줄을 지우거나 고쳤을 때, 다른 파일을 건드렸을 때, 실행이 오류로 끝났을 때는 반영하지 않고 별도 브랜치에 남긴다. 어디까지 바뀌었는지만 보기 때문에 내용이 맞는지는 결과 기록을 직접 읽어야 한다.

기존 규칙을 바꾸자는 제안은 "확인 필요"로 남는다. 직접 보고 고치면 된다.

## 시작하기
macOS나 Linux에서 git, python3, Claude Code가 필요하다. Codex는 없어도 된다.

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

## 사용하기
| 할 일 | 방법 |
| --- | --- |
| 규칙 추가 | AI에게 "커밋 메시지는 한국어로. 공용 지침으로 올려줘"라고 말한다 |
| inbox 정리 | `bash ~/ai-hub/scripts/review-inbox.sh` |
| 매일 오전 9시에 정리 | `bash ~/ai-hub/scripts/schedule.sh on` (끄기: `off`) |
| 정리 되돌리기 | 정리 끝에 나오는 `git revert` 명령을 실행한다 |
| 작업 기록 | AI에게 "어제 일일 기록 만들어줘", "지난주 요약해줘"라고 말한다 |
| 지난 결정 찾기 | `python3 ~/ai-hub/scripts/ltm.py search <키워드>` |
| 스킬 추가 | `skills/<이름>/SKILL.md`를 만들고 `bash ~/ai-hub/scripts/link.sh` |
| 여러 컴퓨터 맞추기 | `bash ~/ai-hub/scripts/sync.sh` (GitHub 비공개 저장소만) |
| 연결 해제 | `bash ~/ai-hub/scripts/unlink.sh` |

정리할 때마다 Claude 사용량이 든다. inbox가 비어 있으면 실행하지 않는다. 제안과 정리 결과가 어떻게 생겼는지는 [examples/](examples/README.md)에 있다.

## 폴더 구조
| 위치 | 용도 |
| --- | --- |
| `AGENTS.md` | 모든 에이전트가 읽는 공용 지침 |
| `memory/` | 나에 대한 사실, 선호, 프로젝트 맥락 |
| `skills/` | 반복하는 작업 절차 |
| `knowledge/` | 주제별 지식 |
| `inbox/` | 지시, 제안, 정리 결과 |
| `worklog/` | 일일 기록, 주간 요약, 장기 메모리 |
| `scripts/` | 설치, 정리, 동기화 도구 |
| `tests/` | 스크립트 검사 |

Obsidian에서 이 폴더를 볼트로 열어서 봐도 된다. `worklog/ltm.md`의 표는 Dataview 플러그인이 있어야 보인다.

## 주의
- API 키는 이 폴더에 두지 않는다. commit 전에 키처럼 보이는 값을 막긴 하지만 전부 잡지는 못한다.
- 저장소가 공개 상태이면 `sync.sh`는 올리지 않는다.
- 일일 기록은 git commit만 보고 만든다. AI와 나눈 대화는 들어가지 않는다.

## 테스트
```bash
bash tests/run.sh
```
임시 폴더에서 돌아가고 Claude 사용량은 들지 않는다.

## 라이선스
[MIT](LICENSE)
