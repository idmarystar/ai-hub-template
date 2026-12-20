# ai-hub

여러 AI 에이전트(Claude Code, Codex)가 지침, 스킬, 기억을 한곳에서 읽게 하고, AI가 제안한 변경은 검사를 거쳐야만 반영되게 하는 개인용 저장소 템플릿.

> A personal hub that lets Claude Code and Codex share one set of instructions, skills and memory. Agents leave proposals in `inbox/` instead of editing the source, and a review script merges only changes that pass its checks. Documentation is in Korean.

상태: 초안. 실제로 쓰고 있는 개인 저장소의 구조를 공개용으로 줄이고 다시 만든 것이다. 정리 작업은 아직 가짜 AI로만 검사했다.

## 해결하려는 문제
- AI 도구마다 지침과 스킬이 따로 있어 같은 설명을 반복한다.
- AI가 지침과 기억을 직접 고치면, 추측이 규칙이 되거나 기존 규칙이 사라져도 알기 어렵다.
- 대화가 끝나면 무엇을 왜 정했는지 남지 않는다.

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

| 누가 | 하는 일 | 제한 |
| --- | --- | --- |
| 작업 중인 AI | `inbox/`에 지시와 제안을 남김 | 지침과 기억을 직접 고치지 않도록 `AGENTS.md`로 금지 |
| 정리하는 AI | 제안을 읽고 알맞은 파일에 줄을 추가 | 명령 실행 도구를 주지 않음 |
| 스크립트 | 바뀐 범위 검사, 보관, commit | push하지 않음 |
| 사용자 | 결과 기록을 보고 "확인 필요" 항목을 결정 | |

정리 스크립트는 아래 중 하나라도 해당하면 반영하지 않는다.
- 지침, 기억, 지식, 스킬이 아닌 파일이 바뀜
- 기존 줄을 지우거나 고침
- 결과 기록이 없거나 AI 실행이 오류로 끝남

## 시작하기
필요한 것: macOS 또는 Linux, git, python3, Claude Code(정리 작업에 사용). Codex는 선택.

1. 이 페이지에서 **Use this template → Create a new repository**를 누르고 **Private**을 고른다.
   - 개인용으로 쓸 때는 Fork하지 않는다. 공개 저장소를 Fork하면 내 저장소도 공개되어 개인 기록이 그대로 드러난다.
   - Fork는 이 템플릿을 개선해 Pull Request를 보낼 때 쓴다.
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
| 하고 싶은 일 | 방법 |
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

정리 작업은 실행할 때마다 Claude 사용량을 쓴다. inbox가 비어 있으면 AI를 부르지 않는다.

실제로 어떤 파일이 오가는지는 [examples/](examples/README.md)를 본다.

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

Obsidian에서 이 폴더를 볼트로 열면 노트로 읽고 고칠 수 있다. `worklog/ltm.md`의 표는 Dataview 플러그인이 있어야 보인다.

## 안전을 위해 정한 것
- `sync.sh`는 저장소가 공개 상태이면 올리지 않는다.
- commit 전에 API 키처럼 보이는 값을 찾아 막는다. 모든 비밀 값을 찾아 주지는 않으므로 키는 이 폴더에 두지 않는다.
- `setup.sh`는 이 저장소를 가리키는 링크만 만든다. 같은 이름의 파일이 있으면 건너뛴다.

## 한계
- 검사는 바뀐 범위만 본다. 추가된 문장이 맞는 내용인지는 결과 기록을 보고 판단해야 한다.
- 기존 규칙을 바꾸는 일은 자동으로 하지 않는다. "확인 필요"에 남은 항목을 직접 고친다.
- AI와 나눈 대화는 읽지 않는다. 일일 기록의 재료는 git commit이다.

## 검사 실행
```bash
bash tests/run.sh
```
임시 폴더에서 가짜 AI로 실행한다. 내 설정을 바꾸거나 Claude 사용량을 쓰지 않는다.

## 라이선스
[MIT](LICENSE)
