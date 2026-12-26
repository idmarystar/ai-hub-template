---
name: worklog-weekly
description: 지난주 일일 기록에서 결정, 결과, 배운 점만 골라 ~/ai-hub/worklog/weekly/YYYY-Www.md에 남기고, 오래 쓸 항목을 장기 메모리(worklog/ltm/ 노트)에 넣는다. Hermes의 매주 예약 작업이 쓰고, 사용자가 "지난주 요약해줘"처럼 주간 요약을 요청할 때도 쓴다.
---

# 주간 요약과 장기 메모리 정리

## 언제 쓰나
- 매주 월요일 오전 예약 작업이 지난주를 정리할 때
- 사용자가 지난주나 특정 주(월요일부터 일요일까지)의 요약을 요청할 때

## 절차
1. 대상 주를 정한다. 요청에 없으면 실행 시각 기준 지난주다. 파일 이름은 ISO 주 번호(`2026-W50`)를 쓴다.
2. `~/ai-hub/worklog/weekly/<주>.md`가 이미 있으면 "이미 있음"으로 끝낸다.
3. 그 주의 `~/ai-hub/worklog/daily/*.md`를 모두 읽는다. 하나도 없으면 "기록 없음"으로 끝낸다.
4. 남길 항목을 고른다. 기준은 하나다: 다음 작업에서 다시 쓸 정보인가.
   - 남긴다: 정한 규칙과 구조, 바뀐 위치와 경로, 끝난 결과물, 실패에서 배운 점
   - 뺀다: 진행 과정, 한 번만 쓰는 값, 이미 끝나 다시 볼 일 없는 잡무
5. 아래 형식으로 주간 파일을 쓴다.
6. 장기 메모리에 넣는다. 오래 쓸 항목마다:
   - 먼저 찾는다: `python3 ~/ai-hub/scripts/ltm.py search <키워드>`
   - 같은 내용이 있으면 넣지 않는다.
   - 기존 기록이 이번 결정으로 틀려졌으면 새 기록을 넣고 옛 기록을 `ltm.py retire <옛 id> --by <새 id>`로 바꾼다. 지우지 않는다.
   - 새로 넣는다: `python3 ~/ai-hub/scripts/ltm.py add --date <결정한 날> --topic "<짧은 주제>" --summary "<한 줄 요약>" --source "worklog/weekly/<주>.md" --tags <관련 태그>`
   - 주제는 기존 주제 이름을 재사용한다. `ltm.py index`로 확인한다.
7. Hermes로 실행 중이면 자체 메모리의 목차를 갱신한다. 다른 AI는 건너뛴다.
   - `python3 ~/ai-hub/scripts/ltm.py index` 결과를 본다.
   - memory 도구(target "memory")에 "ai-hub 장기 메모리 목차"로 시작하는 항목을 하나만 둔다. 없으면 add, 있으면 patch.
   - 형식: `ai-hub 장기 메모리 목차 (조회: ltm-lookup 스킬). <주제> → <id>; ...` 900자 이내.
   - 다 들어가지 않으면 자주 쓰는 주제와 최근 주제를 남기고 끝에 "전체는 ltm.py index"를 붙인다.
8. commit한다.
   - `git -C ~/ai-hub add worklog/weekly/<주>.md worklog/ltm/`
   - `git -C ~/ai-hub commit -m "worklog: weekly <주> (<AI 이름>)"`

## 형식
```markdown
---
name: weekly-<주>
description: <주>(<시작일>~<끝일>) 요약. <가장 중요한 결정 한 줄>
---
# <주> 주간 요약

## 결정
- <정한 것>. 근거: daily/<날짜>.md

## 결과
- <끝난 결과물과 위치>. 근거: daily/<날짜>.md

## 배운 점
- <다음에 다르게 할 것>. 근거: daily/<날짜>.md

## 장기 메모리
- 추가: <id> <주제>
- 교체: <옛 id> → <새 id>
```

## 쓰는 법
- 개조식, 짧고 쉬운 한국어 문장. 볼드체, 가운데점, 긴 대시를 쓰지 않는다.
- 일일 기록에 없는 내용을 지어내지 않는다.

## 금지
- 일일 기록 수정과 삭제. 장기 메모리 행 삭제(retire만 쓴다).
- `memory/`, `skills/`, `knowledge/`, `AGENTS.md` 수정. 그곳에 반영할 내용은 `inbox/<날짜>-<주제>.md` 제안 파일로 남긴다. 첫 줄은 `작성: <AI 이름>`.
- git push. 원격 저장소 변경.
