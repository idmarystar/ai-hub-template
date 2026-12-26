---
name: ltm-lookup
description: ai-hub 장기 메모리(~/ai-hub/worklog/ltm/의 mem-0000.md 노트)에서 id나 키워드로 지난 결정과 결과를 찾고 원본 기록을 읽는다. 메모리 목차에서 mem-0000 형식의 id를 볼 때, 또는 사용자가 "전에 어떻게 정했지", "지난번 그 작업" 같은 과거 맥락을 물을 때 쓴다.
---

# 장기 메모리 조회

## 언제 쓰나
- Hermes 메모리 목차의 id(예: `mem-0002`)가 지금 작업과 관련 있을 때
- 사용자가 지난 결정, 이전 작업, 정한 규칙을 물을 때

## 절차
1. id를 알면: `python3 ~/ai-hub/scripts/ltm.py get <id>`
2. id를 모르면 키워드로 찾는다. 여러 키워드는 모두 포함하는 행만 나온다.
   - `python3 ~/ai-hub/scripts/ltm.py search <키워드> [<키워드> ...]`
   - 주제 목록: `python3 ~/ai-hub/scripts/ltm.py index`
   - 없으면 키워드를 줄이거나 바꿔 다시 찾는다. 교체된 기록까지 보려면 `--all`.
3. 결과의 원본 위치(`source`) 파일을 읽어 자세한 내용을 확인한다. 원본은 `~/ai-hub` 기준 경로다.
4. 그래도 없으면 `~/ai-hub/worklog/daily/`를 grep한다. Hermes라면 `session_search`로 지난 대화도 찾는다.
5. 답할 때 근거로 id와 원본 경로를 적는다.

## 주의
- 노트를 직접 열어도 된다: `~/ai-hub/worklog/ltm/<id>.md`. 앞부분(frontmatter)에 날짜, 주제, 태그, 원본, 상태가 있다.
- 조회만 한다. 기록 추가와 교체는 worklog-weekly 스킬이 한다.
- 결과가 retired면 superseded_by의 새 기록을 따른다.
