---
name: regen-data
description: 유니티 덤프 → 생성기 → CoreData·CoreGolden·MapData 갱신(비교 후 반영)
---

# 생성 데이터 갱신

생성물은 손으로 고치지 않는다. 스크립트 설명은 `Builds/RobloxTest/tools/README_tools.md`(Unity 프로젝트 쪽).
인자로 대상을 받으면 그것만 한다(`core` / `golden` / `map`). 없으면 무엇을 갱신할지 묻는다.

| 대상 | 덤프(Unity MCP `eval`, 읽기 전용) | export JSON | 생성기 | 반영 위치 |
|---|---|---|---|---|
| core | `nightduty_rbx_coredump.cs` 본문 | `core_data.json` | `core_payload.py` | `src\shared\Shared\Core\CoreData.luau` |
| golden | `nightduty_rbx_coregolden.cs` 본문 | `core_golden.json` | `core_golden_payload.py` | `src\tests\CoreGolden.luau` |
| map | `nightduty_rbx_export.cs` `targets` 모드 | `targets.json` | `targets_payload.py` | `src\shared\Shared\MapData.luau` |

## 순서
1. `editor_status`가 ready, `console_status` 에러 0인지 확인한다.
2. 덤프를 뜬다. JSON은 `Builds/RobloxTest/export/` 아래에만 쓴다.
   - `map`은 PlayScene이 열려 있어야 한다. 모드는 `%TEMP%/nightduty_rbx_mode.txt` 한 줄이고, `scratch`를 붙이면 `export/_scratch/`에 쓴다.
3. **스크래치패드에 먼저 생성한다.**
   ```bash
   uv run --no-project python -X utf8 "<tools>/<생성기>.py" "<export>/<json>" "<scratchpad>/<이름>.luau"
   ```
4. `src`의 현재 파일과 `diff`하고 늘어난 줄·줄어든 줄을 요약해 보인다. 항목이 **사라지면** 원인을 확인하기 전에는 반영하지 않는다.
5. 확인받은 뒤 `cp`로 반영한다(Edit/Write는 생성 파일 훅이 막는다). 생성기를 Windows에서 돌리면 `src`와 같은 CRLF다.
6. 해당 테스트를 Play 서버에서 돌린다. `map`이 바뀌면 `tools/rbx_targets_setup.luau`로 `JudgeTargets` 재설치가 필요한지 확인하고, rbx_check를 돌린다.

## 함정
- **`export/`의 JSON이 최신이라고 가정하지 않는다.** 수정 시각을 확인하고, 이번에 새로 뜬 덤프를 쓴다. `scratch` 모드로 뜬 덤프는 `export/_scratch/`에 있어 `export/` 쪽이 더 낡았을 수 있다.
- `targets_payload.py`의 세 번째 인자부터는 넣을 런타임 대상 ID 선택이다. 없으면 전부 넣는다.
- DT 값과 기획서가 다르면 사용자에게 확인한다.
