---
name: worklog-daily
description: 하루치 git commit을 읽고 한 일, 결정, 남은 일을 ~/ai-hub/worklog/daily/YYYY-MM-DD.md에 남긴다. 사용자가 "어제 일일 기록 만들어줘"처럼 날짜별 기록을 요청할 때 쓴다.
---

# 일일 작업 기록

## 언제 쓰나
- 사용자가 특정 날짜의 기록을 요청할 때

## 절차
1. 날짜를 정한다. 요청에 날짜가 있으면 그 날짜 하나다. 없으면 실행 시각 기준 어제부터 7일 전까지 중 `~/ai-hub/worklog/daily/<날짜>.md`가 없는 날 전부다. Mac이 꺼져 있어 빠진 날을 이렇게 채운다. 날짜마다 아래 2~7을 오래된 날부터 반복한다.
2. `~/ai-hub/worklog/daily/<날짜>.md`가 이미 있으면 그 날짜는 건너뛴다.
3. 재료를 모은다: `python3 ~/ai-hub/scripts/collect_day.py <날짜>`
4. commit 목록만으로 의미를 알 수 없으면 원본을 읽는다.
   - 그 commit이 있는 저장소에서 `git show --stat <sha>`, 바뀐 파일 본문
   - `inbox/reports/<날짜>-*.md`, `inbox/directives/` 파일은 결정과 규칙 변경의 근거다
5. commit이 없으면 그 날짜는 파일 없이 건너뛴다.
6. 아래 형식으로 파일을 쓴다.
7. 그 파일만 commit한다.
   - `git -C ~/ai-hub add worklog/daily/<날짜>.md`
   - `git -C ~/ai-hub commit -m "worklog: daily <날짜> (<AI 이름>)"`

## 형식
```markdown
---
name: daily-<날짜>
description: <날짜> 작업 기록. <가장 중요한 일 한 줄>
---
# <날짜> 작업 기록

## 한 일
- <무엇을 했는지>. 근거: `<sha>`

## 결정
- <정한 것과 이유 한 줄>. 근거: <파일 경로나 sha>

## 남은 일
- <끝나지 않았거나 다음에 할 일>

## 원본
- commit: <sha 목록>
```

## 쓰는 법
- 개조식, 짧고 쉬운 한국어 문장. 한 줄에 한 가지.
- 볼드체, 가운데점, 긴 대시를 쓰지 않는다.
- 사실만 쓴다. commit 메시지와 파일에서 확인한 것만 적고 추측하지 않는다.
- 같은 일을 한 여러 commit은 한 줄로 묶는다. Obsidian 자동 commit(`vault:`)은 바뀐 노트가 무엇인지만 적는다.
- 섹션에 쓸 내용이 없으면 "없음"이라고 쓴다.

## 금지
- 다른 파일 수정과 삭제. 이미 있는 일일 기록 덮어쓰기.
- git push. 원격 저장소 변경.
