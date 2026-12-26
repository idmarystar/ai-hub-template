# hermes

[Hermes Agent](https://github.com/NousResearch/hermes-agent)가 작업 기록과 장기 메모리를 맡는다. 쓰지 않아도 나머지 기능은 그대로 돌아간다.

## 맡는 일
| 시각 | 스킬 | 읽는 것 | 남기는 것 |
| --- | --- | --- | --- |
| 매일 08:30 | `worklog-daily` | 전날 git commit과 Hermes 대화 | `worklog/daily/2026-01-05.md` |
| 월요일 08:45 | `worklog-weekly` | 지난주 일일 기록 | `worklog/weekly/2026-W02.md`, `worklog/ltm/` 노트, 메모리 목차 |
| 필요할 때 | `ltm-lookup` | 장기 메모리와 원본 기록 | 없음 |

컴퓨터가 꺼져 있어 기록이 빠지면 다음 실행 때 최근 7일 안에서 채운다. 이미 있는 기록은 덮어쓰지 않는다.

`inbox/` 정리는 Hermes가 하지 않는다. 지침을 바꾸는 일은 `scripts/review-inbox.sh`가 검사를 거쳐 처리하고, Hermes는 바꾸고 싶은 것이 있으면 다른 AI처럼 `inbox/`에 제안을 남긴다.

## 메모리에는 목차만
Hermes의 자체 메모리(`MEMORY.md`)는 기본 2,200자까지만 들어간다. 그래서 내용은 `worklog/ltm/`에 노트로 쌓고, 자체 메모리에는 어떤 주제가 몇 번 노트에 있는지만 적는다.

```
ai-hub 장기 메모리 목차 (조회: ltm-lookup 스킬). 배포 → mem-0002; 커밋 규칙 → mem-0005
```

관련 있는 주제가 나오면 `ltm-lookup` 스킬로 노트를 찾고, 노트에 적힌 원본 기록까지 따라가 읽는다. 결정이 바뀌면 옛 노트는 지우지 않고 `retired`로 표시해 새 노트와 잇는다.

## 켜기
먼저 [시작하기](../README.md#시작하기)를 끝낸다.

1. [공식 안내](https://hermes-agent.nousresearch.com/docs/)대로 Hermes Agent를 설치하고 `hermes setup`으로 모델을 연결한다.
2. gateway를 등록한다. 예약 작업은 gateway가 떠 있어야 돈다.
   ```bash
   hermes gateway install
   ```
3. 스킬을 연결하고 예약 작업을 등록한다.
   ```bash
   bash ~/ai-hub/hermes/setup.sh on
   ```
4. 다음 실행 시각을 확인한다.
   ```bash
   hermes cron status
   ```

끌 때는 `bash ~/ai-hub/hermes/setup.sh off`를 실행한다. 기록은 남는다.

## 직접 실행
```bash
hermes cron run worklog-daily
hermes -z "worklog-daily 스킬로 2026-01-05 기록을 만들어줘"
```

실행할 때마다 연결한 모델의 사용량이 든다.
