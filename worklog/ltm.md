---
name: ltm
description: 장기 메모리 전체 표. 기록은 worklog/ltm/ 폴더의 노트 하나에 하나씩 있다. Obsidian Dataview 플러그인이 있어야 표가 보인다.
---
# 장기 메모리

## 현재 기록
```dataview
TABLE date AS 날짜, topic AS 주제, source AS 원본, tags AS 태그
FROM "worklog/ltm"
WHERE status = "active"
SORT topic ASC, id ASC
```

## 교체된 기록
```dataview
TABLE date AS 날짜, topic AS 주제, superseded_by AS 새 기록
FROM "worklog/ltm"
WHERE status = "retired"
SORT id ASC
```
