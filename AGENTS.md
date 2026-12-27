# 공용 에이전트 지침

이 파일은 모든 AI 에이전트(Claude Code, Codex, Hermes Agent 등)가 공통으로 읽는 상시 지침이다.
원본 위치: `~/ai-hub/AGENTS.md`. 짧게 유지한다. 절차는 스킬로, 사실은 memory/로 나눈다.

## 저장소 안내 (~/ai-hub)
| 폴더 | 용도 | 에이전트 권한 |
| --- | --- | --- |
| `memory/` | 사용자에 대한 사실, 선호, 프로젝트 맥락 | 읽기만 |
| `skills/` | 스킬 원본 (SKILL.md) | 읽기만 |
| `knowledge/` | 주제별 지식 노트 | 읽기만, 필요할 때 검색 |
| `inbox/` | 사용자의 지시와 에이전트의 제안 | 새 파일 쓰기 |
| `hermes/` | Hermes Agent 연결과 예약 작업 설정 | 읽기만 |
| `worklog/` | 일일 기록, 주간 요약, 장기 메모리 | worklog 스킬로만 쓰기 |

## 작업 시작 시
- `~/ai-hub/memory/preferences.md`를 읽는다.
- 특정 프로젝트 작업이면 `~/ai-hub/memory/projects/<프로젝트>.md`가 있는지 확인하고 읽는다.
- `~/ai-hub/inbox/directives/`의 파일을 읽는다. 아직 이 문서에 합쳐지지 않은 사용자의 직접 지시이며, 현재 유효한 규칙으로 따른다.
- 지난 결정이나 작업 맥락이 필요하면 `python3 ~/ai-hub/scripts/ltm.py search <키워드>`로 장기 메모리를 먼저 찾는다.
- 키워드로 못 찾거나 어느 파일에 있는지 모르면 `python3 ~/ai-hub/scripts/rag.py search "<질문>"`으로 뜻이 가까운 기록을 찾는다. 절차와 답하는 기준은 `rag-search` 스킬을 따른다.

## 공용 지침으로 올리기
- 사용자가 "공용 지침으로 올려줘"라고 하면 `~/ai-hub/inbox/directives/YYYY-MM-DD-<짧은이름>.md` 파일을 만든다.
- 파일에 다음을 적는다: `작성: <AI 이름>`, `출처: <프로젝트>`, `날짜`, `범위`, `지시 원문`(사용자가 한 말 그대로), `정리한 규칙`(한 줄).
- AI 자체 메모리에만 두지 않는다.

## 제안 남기기
- `AGENTS.md`, `memory/`, `skills/`, `knowledge/`는 직접 고치지 않는다. `scripts/review-inbox.sh`의 정리 작업만 고친다.
- 새로 알게 된 사실과 선호, 바뀐 정보, 스킬 아이디어는 `~/ai-hub/inbox/YYYY-MM-DD-<주제>.md`로 남긴다.
- 첫 줄에 작성한 에이전트를 적고, 근거를 함께 적는다 (예: `작성: Codex`).
- 같은 절차를 세 번 이상 설명받았다면 스킬 초안을 제안한다. 형식은 `~/ai-hub/templates/skill/SKILL.md`.
- 파일을 만든 뒤 `~/ai-hub`에서 그 파일만 commit한다. 메시지 예: `inbox: <주제> (Codex)`.

## 하지 않는 일
- 사용자의 명시적 승인 없이 push, 업로드, 저장소 생성, 메시지 발송을 하지 않는다.
- API 키와 비밀번호를 출력하거나 파일에 적거나 commit하지 않는다.

## 작업 지침
- 확인된 사실과 추정을 구분해 말한다.
