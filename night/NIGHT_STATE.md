# 야간 작업 상태 (다음 실행: 화면 확인 V0 → V7, 2026-12-23 작성)

> night-run.ps1과 Claude가 함께 쓰는 파일이다. 단계 줄의 앞부분 `- [ ] ID `는 형식을 바꾸지 않는다(스크립트가 읽는다).
> 표시: `[ ]` 할 일 · `[x]` 완료(스크립트가 커밋) · `[!]` 막힘(뒤에 사유 1줄)
> 지난 기록: `night/REPORT_2026-12-22.md`(N1~X6·B1~B4f의 결과·인계 메모·결정 기록 전부). 필요한 것만 Grep으로 찾는다.
> Rojo가 꺼지면 실행기가 단계를 돌리지 않고 기다린다. 단계 중에 Rojo가 꺼진 것을 알면 src를 더 고치지 말고 `[!] Rojo 끊김`으로 막는다.

## 단계
### 화면 확인 (사용자 요청 2026-12-23: DevLight를 켜고 스크린샷을 찍어 가며 확인할 수 있는 작업)
> **무엇을 고치나:** 화면에서 본 문제 중 ① 원인이 `src/` 코드에 있고 ② 유니티 원본(코드·MapData 좌표)과 다르다는 것을 확인했고 ③ 작은 수정인 것만 고친다. 고친 뒤 같은 카메라로 다시 찍어 전후를 남긴다. 단계당 최대 3건.
> **고치지 않고 적는 것:** 맵 파트·문·메시·조명 값 등 `src/` 밖의 것, 유니티도 똑같은 것, 기획·취향 판단이 필요한 것, 상자 대역 모양과 「[임시]」 이름표(의도된 임시). `night/notes/<단계ID>.md`에 표로 적는다: 자리(좌표) · 무엇이 이상한지 · 사진 파일 · 원인 추정 · 고칠 곳 후보.
> **판단은 사진과 숫자를 같이:** 뜬 것·묻힌 것·가림은 사진에서 의심한 뒤 레이캐스트나 좌표로 확인한다. 화면만 보고 단정하지 않는다.
> **사슬 없음:** 앞 단계가 `[!]`여도 뒤 단계를 진행한다. 단, V0에서 화면이 안 찍히면 V1~V7은 모두 `[!] 화면 안 찍힘`으로 넘긴다.

- [x] V0 촬영 점검과 기준선(코드 수정 없음) — 편집 rbx_check·Play RunAllTests를 「기준선」과 비교. `STEP_PROMPT.md` 「스크린샷」 절차로 `night 4` → 복도 끝 모형을 (-98,11,62)에서 (-113,8,62)로 찍어 3D 화면이 나오는지 확인한다(2026-12-23 낮에 이 자리에서 검은 상자 대역과 EXIT 표지, 오른쪽 위 수칙 목록이 찍혔다).
- [x] V1 사다리 방 기본 빛 이식(저장한 밝기 0.02의 화면은 못 찍음 — `night/notes/V1.md`) — 유니티 `Assets/_Game/Flow/Direction/DirectionStage.cs` 876~908행(`LadderRoom`·`EnsureLadderLight`). Spot 등 하나를 런타임에 세운다(맵은 고치지 않음, 좌표·거리는 `UnityFrame`으로 변환, 그림자 없음, 두 번 세우지 않기). 유니티의 목표는 「소등된 교실과 같은 밝기」다. DevLight **끈** 상태로 사다리 방과 교실을 같은 노출로 전·후 찍어 비교하고, Roblox 밝기 배율은 그 사진으로 정해 「결정 기록」에 적는다. `DirectionService.luau` 19행 「아직 없음」 주석과 변경기록 §4의 「사다리 방 빛」도 고친다.
- [x] V2 근무 물건 보임(3건 고침, 고친 뒤 외곽선 화면은 못 찍음 — `night/notes/V2.md`) — `DutyController`의 biology 책(임시 파트)·출입 카드(자리마다)·열쇠함·근무일지·전화를 각각 플레이어 눈높이 1.5~3 m에서 찍는다. 확인: 가려지거나 떠 있거나 책상에 묻히지 않는지, 조준하면 외곽선과 [E] 안내가 뜨는지. 변경기록 §4의 「열쇠함 카드(가려짐 가능)」를 이번에 확정한다. 자리는 유니티 `DutyStage.cs`와 대조.
- [x] V3a 대역 자리(서 있는 것)(방향 1건 고침 — `night/notes/V3a.md`) — 소년(`night 4` → `enc 120002`)·소녀(120003)·노란 얼굴 문(120006)·복도 끝 모형(120007)·창밖 얼굴(`night 3` → 120014)·현관 나무(`night 3`)와 복도로 나온 나무(120011)·없던 문(120013)을 하나씩 찍는다. 확인: 발이 바닥에 닿는지, 벽·가구에 묻히지 않는지, 바라보는 방향, 유니티 기준점(MapData)과 같은 자리인지.
- [x] V3b 사건 연출(움직이는 것)(코드 변경 없음, 복도 등 깜빡임·놀람 얼굴 화면은 미확인 — `night/notes/V3b.md`) — 시체 낙하(120012)·모형 급습(`night 5` → 120008)·소등(120009)·발소리 복도 등(120004·120016)·원거리 힐끗(`night 3` → `enc fake.glimpse`, zone 2나 6)·위반 놀람. 시간이 짧은 것은 서버 로그나 대역 속성으로 시점을 잡아 전·중·후로 찍는다. 화면이 5 fps라 놓칠 수 있다 — 두 번 놓치면 「미확인」으로 적고 넘어간다. 소등·화면 효과는 DevLight를 끄고 찍는다(DevLight가 후처리 효과를 끈다).
- [x] V4 HUD 글자와 배치(1건 고침 — `night/notes/V4.md`) — 점검 지시·근무 지시 문자·수칙 목록(변조된 글·검은 줄 포함: `paradox 110006`)·「[임시] 전화벨」·하루 요약(`endnight`)·배터리 표시(오른쪽 위 네모 두 개가 예비 배터리 그림인지 깨진 글자인지)·상호작용 안내를 찍는다. 확인: 글자 잘림·겹침·화면 밖으로 나감·읽히는 대비·한글 깨짐·리치 텍스트 태그 노출. 태블릿(P4)에서 바뀔 임시 HUD이므로 읽는 데 지장이 있는 것만 고치고 디자인은 바꾸지 않는다.
- [x] V5a 맵 순찰 1(코드 수정 없음)(이상 3건 기록 — `night/notes/V5.md`) — 현관·복도(동·서·끝)·경비실·교실·사다리 방. 자리마다 DevLight 켜고 1~2장. 확인: 벽·바닥 구멍, 텍스처 없음·깨짐, 겹쳐 깜빡이는 면, 떠 있거나 묻힌 소품, 문틀 틈. 알려진 문제를 다시 적지 않게 명세 문서의 맵 예외를 먼저 Grep. 결과는 `night/notes/V5.md`.
- [x] V5b 맵 순찰 2(코드 수정 없음)(이상 1건 기록, 지하·위층은 안 봄 — `night/notes/V5.md`) — 과학실·도서관·화장실·체육관(Gym)·지하와 V5a에서 남은 곳. V5a와 같은 방법으로 `night/notes/V5.md`에 이어 적는다.
- [x] V6 실제 밝기 순찰(코드 수정 없음)(8곳, 손전등 벽 투과는 결론 못 냄·현관과 동쪽 복도는 안 찍음 — `night/notes/V6.md`) — DevLight **끈** 상태로 V5와 같은 자리에서 손전등 끔/켬을 짝으로 찍는다. 확인: 손전등을 켜도 아무것도 안 보이는 곳, 혼자 너무 밝은 곳, 손전등 빛이 벽을 뚫는 곳. 조명 값은 고치지 말고 `night/notes/V6.md`에 표로 적는다.
- [x] V7 문 자세(코드 수정 없음)(막힌 문 4개가 살짝 열려 있음, 유니티는 닫음 — `night/notes/V7.md`) — 서버에서 `Openable` 문마다 닫힘·열림 자세의 상자가 벽·가구·다른 문과 겹치는 양을 재서 큰 것부터 추리고, 상위 문만 `doors true` 상태로 찍어 확인한다. 유니티도 겹치는지 문 데이터와 대조. `night/notes/V7.md`.

## 추가 작업 (본 단계가 다 끝나거나 막힌 뒤, 위에서부터)
- [x] B4g Play 검증(코드 수정 없음)(1-3 교실과 과학실 사이 벽은 뚫음, 다른 벽은 안 잼 — `night/notes/V6.md` 「B4g 결론」): 손전등 빛이 벽을 뚫는지 결론 내기 — `night/notes/V6.md` 「손전등이 벽을 뚫는지」와 같은 배치(DevLight 끔, 클라에서 맵 등 끔, 손전등은 1-3 교실, 카메라는 과학실)에서 손전등만 끔→켬→끔→켬으로 바꾸며 매번 10초 넘게 기다려 찍고 밝기를 잰다. 비교용으로 손전등을 반대쪽(-Z)으로 돌린 것도 1장. 시작 전에 배터리를 확인한다. 결과는 `night/notes/V6.md`에 이어 적고, 뚫는다면 원인 추정과 고칠 곳 후보만 적는다.
- [x] B4h Play 검증(코드 수정 없음)(① 버그 있음: 교체가 새 밤까지 이어짐 ② 유니티와 같음 — `night/notes/B4h.md`): 변경기록 §4의 「Play 미확인」 중 두 가지 — ① `BatteryService` `swapGen`: 배터리 교체 도중에 `night`를 다시 걸었을 때 이전 교체가 새 밤의 배터리 값·예비 개수를 덮어쓰지 않는지 ② `enc 110002`로 저절로 열린 문을 볼 때 `DoorAutoOpenObserved`가 나가고, 그 문을 플레이어가 받아들였을 때(`Accepted(Player)`)의 판정이 유니티 원본과 같은지. 서버 값과 로그로 재서 `night/notes/B4h.md`에 표로 적는다. 버그는 재현 방법과 원인 추정만 적는다.
- [x] B4i Play 화면 확인(코드 수정 없음)(화면은 모두 정상, 닫힌 1-3 서랍이 거의 안 열리는 문제 1건 기록 — `night/notes/B4i.md`): V2·V3a·V3b에서 고친 뒤 못 찍은 화면 — biology 책 외곽선과 안내, 1-3 서랍 속 출입 카드 안내, 실제 [E] 키로 책 줍기(`user_keyboard_input`), 도서관 노란 얼굴 문(120006)의 고친 방향, 위반 놀람 얼굴(두 번 놓치면 「미확인」). 카메라 y가 9.3인지 보고 찍는다(최대 10장). 결과는 `night/notes/B4i.md`에 적고, 이상이 있으면 원인 추정만 적는다.

## 기준선
- **복사본 v14(2026-12-23 V3a):** 아래 v12와 같고 Sensor만 59→60.
- **복사본 v12(2026-12-23 V1):** 아래 v11과 같고 Sensor만 57→59.
- **복사본 v11(2026-12-23):** 편집 rbx_check 실패 0/경고 2(SpawnLocation 위치, 수칙 기준점 4개) · Play `RunAllTests` 11종 실패 0(V0 측정: Sensor 57 · Core 183 · Inspection 233 · Program 372 · FinalRule 169 · Duty 99 · Tension 2566 · DirectionFx 59 · Camp 85 · Body 45 · Paradox 529).

## 인계 메모
(각 단계 끝에 다음 단계용 5줄 이내. 다음 실행은 이것부터 읽는다)
- **B4i(2026-12-23) → 다음:** 고칠 것 1건이 남았다. 닫힌 1-3 교탁 서랍은 「[E] 열기」가 뜨는 시선 범위가 위아래 2.2°뿐이다. 유니티는 교탁 몸통을 겨눠도 열린다(`night/notes/B4i.md`). 다른 수납도 같은지는 재지 않았다.
- B4i: 근무 지시는 임시 서버 Script에서 `run:DebugIssueDuty("130009")`(책)·`("130007")`(1-3 서랍 카드)로 바로 낸다. [E]는 `user_keyboard_input` `keyPress` `E`로 눌린다.
- B4i: 놀람 얼굴 화면이 짙은 회색인 것은 상자 대역이 화면을 다 덮어서다. 진짜 모델을 넣기 전에는 다시 찍지 않아도 된다.
- **B4h(2026-12-23) → 다음:** 고칠 것 1건이 남았다. 배터리 교체 중 `night`·붙잡힘·재시작을 하면 이전 교체가 끝까지 가서 충전량을 덮어쓰고 예비 1개를 잃는다. `Begin`에서 `ResetNight`를 부르는 식으로 고치면 유니티의 이월과 어긋난다(`night/notes/B4h.md`).
- B4h: 수칙 위반을 볼 때는 `minute 90`으로 판정 구간에 들어간다. 밤 시작 직후에는 신호가 나가도 판정하지 않는다.
- B4h: 덱에 없는 수칙은 임시 서버 Script에서 `run.Final:AddJudge(ProgramCatalog.Rule(id))`로 붙인다. 같은 Play에서 `night 1`을 되풀이해도 110002는 한 번도 덱에 들지 않았다.
- B4h → B4i: 배터리는 Play 서버에서 `player:SetAttribute("DebugBattery", Vector2.new(충전, 예비))`로 채운다. [E]는 클라 `InteractRequest:FireServer(문 모델)`로 대신할 수 있다(실제 키는 아님).
- **B4g(2026-12-23) → 다음:** 손전등이 1-3 교실과 과학실 사이 벽을 뚫는다. 고치는 일은 `src` 밖(벽 메시·막는 파트)이라 사용자 결정이 필요하다.
- B4g → B4i: 손전등을 켜거나 끄고 13초 뒤에 찍으니 매번 반영됐다. 배터리는 켠 13초에 8~10%씩 줄었다.
- B4g: 클라에서 `Lighting.Technology`를 읽으면 오류로 그 호출이 멈춘다. `LightingStyle`은 읽힌다.
- **V7(2026-12-23) → 다음:** 고칠 것 1건이 남았다. `DoorService.register`가 막힌 문(Sealed)도 `OpenedAtStart`만큼 열어 둔다. 유니티는 `ShutIfAjar`로 닫는다. 고칠 곳은 `night/notes/V7.md` 맨 아래.
- V7: `OpenedAtStart`는 유니티에서 애니메이션 시간 비율이다(각도 비율 아님). 화장실 문은 12.6°가 맞고 지금은 9.6°다.
- V7: 겹침은 파트 상자가 아니라 메시 삼각형으로 잰다(편집 모드 `CreateEditableMeshAsync`, 전체 약 4분). 상자로 재면 문틀이 뚫린 벽이 모두 100%로 나온다.
- **V6(2026-12-23) → V7:** 같은 응답에 이동(`execute_luau`)과 `screen_capture`를 번갈아 넣어도 순서대로 실행된다. 이동 뒤 4초 기다리면 찍혔다.
- V6: 손전등이 벽을 뚫는지는 결론을 못 냈다. 다시 볼 때는 `night/notes/V6.md`의 배치에서 손전등만 껐다 켜며 10초씩 기다린다.
- V6: 카메라를 고정하고 손전등을 볼 때는 `ShotPin` 안에서 `CurrentCamera.FlashlightHolder.CFrame`도 같이 맞춘다. 켜는 것은 `FlashlightState:FireServer(true)`.
- V6 → V7: 도서관과 체육관은 등이 거의 없어 문을 찍으려면 DevLight를 켠다.
- **V5b(2026-12-23) → V6:** V5b 카메라 자리(카메라 → 보는 곳): 과학실 (-110,13,45)→(-88,7,48), 도서관 (66,13.5,92)→(42,7,68), 화장실 (80,12.5,12.5)→(58,7,20), 동쪽 복도 (91,12,36)→(92,8,5)·(90,12,4)→(35,8,4), 체육관 (34,15,-98)→(85,8,-30).
- V5b → V6: 그때 캐릭터 자리(y 7.9): 과학실 (-104,47), 도서관 (60,88), 화장실 (76,15), 동쪽 복도 (91,28)·(85,4), 체육관 (50,-60). 옮긴 뒤 3초 기다리니 다 찍혔다.
- V5b → V6: 도서관 (30,13.5,46)은 문 윗면이 화면을 가리고 (38,11,82)는 책장 속이다. 쓰지 않는다. 손전등은 캐릭터를 따라가므로 카메라만 고정하면 빛 방향이 다를 수 있다.
- **V5a(2026-12-23) → V5b:** HUD는 클라에서 `PlayerGui`의 ScreenGui를 모두 `Enabled=false`로 끄면 된다. 캐릭터 이동은 서버에 임시 RemoteEvent를 두고 클라에서 부르면 한 번에 「이동·카메라·대기」가 된다(Play를 끄면 사라짐).
- V5a → V5b: 먼저 볼 곳 — 과학실 싱크 (-106.2,8.6,41.5)·(-109.5,8.6,41.5)가 떠 있는지, 동쪽 복도 나머지(x 87~95, z 0~38 포함), 책장 `CellShelves` (-46.3,11.4,36.3).
- V5a → V5b: 메시가 찢겨 보이면 유니티와 삼각형 수를 비교한다(편집 모드 `AssetService:CreateEditableMeshAsync(p.MeshContent)`의 `GetFaces`, 유니티는 `eval`). 완전 겹침 검사는 z 10~100, x -28 미만과 가운데 복도만 했다.
- V5a: (-10,7.9,60)은 벽 사이 빈 공간이라 캐릭터가 맵 아래로 떨어진다. 유니티 `capture_scene_view`는 60초 시간 초과가 났으니 쓰지 않는다.
- **V4(2026-12-23) → V5a:** HUD를 뺀 화면이 필요하면 클라에서 `PlayerGui.InspectionOrderHud.Enabled = false`로 오른쪽 목록을 끈다(써 보지는 않음).
- V4: 배터리 옆 네모 두 개는 예비 배터리 빈 칸이다(깨진 글자 아님). 다시 조사하지 않는다.
- V4 → V6: Play 서버에서 `player:SetAttribute("BatteryCharge", 값)`을 주면 배터리 표시가 바뀐다. 손전등 빛까지 따라오는지는 보지 않았다.
- V4: `enc auto`는 켬/끔 전환이고 새 밤에도 이어졌다(두 번째 밤에 치니 다시 켜짐) → 친 뒤 답 문구를 확인한다.
- **V3b(2026-12-23) → V4:** `screen_capture`는 부른 뒤 약 1초 뒤 화면을 찍는다. 짧은 순간은 1초 앞서 `execute_luau`를 끝낸다.
- V3b: 손전등은 왼쪽 클릭(F 아님) 또는 클라 `Remotes.FlashlightState:FireServer(true)`. 촬영이 길어지면 배터리가 0이 되고 `night`로는 채워지지 않았다 → V6은 배터리부터 확인.
- V3b → V6: 소등 120009 때 과학실은 3D가 완전히 검다(`DirectionDarken` -0.25가 겹침). 고칠지는 사용자 결정, `night/notes/V3b.md`.
- V3b → V4: 배터리 그림 옆 네모 두 개는 배터리가 0일 때도 그대로 보인다.
- **V3a(2026-12-23) → V3b:** `enc auto`로 자동 연출을 끄고 찍으면 다른 조우가 끼어들지 않는다(다시 치면 켜짐, `night`를 새로 걸면 다시 쳐야 함). 소년은 카메라를 자리 반대로 돌려야 앉고, 앉은 뒤 곧 머리를 박는다.
- V3a: 캐릭터가 책상·잔해 위에 올라서기 쉽다. 교실은 (-87.3,7.9,29.6), 복도는 (-65,7.9,59)이 평평하다. Dev `target inspect.C-3`은 맵 아래로 떨어지니 쓰지 않는다.
- V3a: 고정 자리 대역은 이제 `MapData.StageAnchors[].Look`을 본다. `stage.legs.ceiling`은 세워 보지 않았다.
- **V2(2026-12-23):** 조준·안내·외곽선은 `ShotPin`이 아니라 캐릭터가 보는 방향을 따른다 → 클라에서 `Character:SetAttribute("FaceLook", Vector3.new(yaw, pitch, 새 번호))`로 돌리고, 카메라 위치를 기준으로 두 번 맞춘다.
- V2: `CanQuery`가 꺼진 맵 파트가 2,060개라 레이·`GetPartBoundsInRadius`에 안 잡힌다. 「맵에 없다」고 판단하기 전에 이름으로 찾는다(V3a·V5에도 해당).
- V2: 캐릭터를 가구에 바짝 세우면 눈높이가 9.3에서 8.6으로 내려간 채 찍힌다. 찍기 전에 카메라 y를 본다.
- **V1(2026-12-23) → V6에서 먼저 볼 것:** 새 Play에서 교실 등이 `Enabled=true`인데 화면에 비치지 않았다(`Brightness`를 바꾸면 비침, 원인 모름). 사다리 방 빛도 안 보일 수 있다. 자세히 `night/notes/V1.md`.
- V1: 클라에서 등 값을 바꾼 뒤에는 3~6초 기다렸다 찍는다(1.5초로는 모자랄 수 있다). 사진 밝기는 `uv run --with pillow python`으로 잰다.
- V1: `RunAllTests`는 서버 `Main`이 시작 중에 죽어도 통과할 수 있다(실제로 한 번 그랬다) → 콘솔 오류 수도 같이 본다.
- **V0(2026-12-23):** 촬영 절차가 그대로 된다. 순서: 새 Play → 클라 `night` 명령 → 서버 `DevLight.On()`과 `Character:PivotTo` → 클라 `ShotPin` → `screen_capture`(카메라 인자 없이).
- `execute_luau`는 `return a, b`에서 첫 값만 돌려준다 → 문자열 하나로 이어서 반환한다. `RunAllTests`는 `start()` 뒤 45초쯤 기다렸다 `read()`하니 끝나 있었다.
- V4용: 오른쪽 위 배터리 그림 옆에 빈 네모 두 개가 V0 사진에도 보인다(예비 배터리 그림인지 깨진 글자인지는 아직 확인 안 함).
- **빈 화면의 원인(2026-12-23 확인):** 지난 Play 스크린샷이 모두 검었던 것은 DevLight나 조명 때문이 아니라 **Studio 창이 최소화**되어 3D를 그리지 않았기 때문이다(HUD만 찍힌다). 이제 실행기가 단계마다 창을 복원한다. 복원 뒤에는 정상으로 찍혔다.
- **Play 중 `screen_capture`의 카메라 인자는 듣지 않는다**(`CameraController`가 매 프레임 덮어쓴다) → `BindToRenderStep`으로 고정한다. 방법은 `STEP_PROMPT.md` 「스크린샷」.
- Dev 명령은 클라에서 `Remotes.DevCommand:FireServer("night", 4)`처럼 인자를 나눠 보낸다. `enc` 인자는 문자열("120002"). RunAllTests 뒤에는 연출이 안 뜰 수 있으니 촬영은 새 Play에서 `night`부터.
- 소년은 120001이 아니라 120002로 세운다(편성이 합친다). 소년은 (-76,10,26)에서 보이고, 소녀 칸은 (62,10,20)에서 보인다. 노란 얼굴 문은 (38,12,47) 근처 도서관 정문, 창밖 얼굴은 (74,9,62)를 (64,10,61)에서, 시체는 교실 (-80,10,26)에서 -X쪽 (-86,5,24), 현관 나무는 (-21,8,61). (-33,11,61)에서 나무 쪽은 벽 구멍 너머로 보이니 자리를 바꿀 것.
- 대역은 `Workspace.DirectionLocal` 아래, 모델 이름이 대역 모양 이름이다(모형 = `mob.dummy.stand`). 「남아 있는지」는 투명도도 같이 본다. 문 위치는 모델 피벗이 아니라 `ClosedCFrame` 평균.
- 실행 중 상태를 읽거나 축을 올리려면 Play 중 임시 서버 Script(`require(ServerScriptService.Services.NightService).RunOf(p)`). `execute_luau`의 `require`는 별도 사본이다. 끝나면 `Destroy`.
- Bash에서 `$TEMP`·`$(...)`·`cd ... &&`를 쓰면 권한에 막힌 적이 있다 → 경로는 문자 그대로, 명령은 하나씩.

## 결과
(단계마다 3줄: 무엇을 했나 / 테스트·rbx_check / 저장 버전)
- **V0:** 촬영 점검. `night 4` 복도 끝에서 3D 화면이 정상으로 찍혔다(모형 대역·EXIT·수칙 목록). 코드·인스턴스 변경 없음.
  - 편집 rbx_check 실패 0/경고 2(기준선과 같음) · Play RunAllTests 11종 실패 0(숫자는 「기준선」).
  - 저장 안 함(바뀐 것 없음, 복사본 v11 그대로).
- **V1:** `DirectionService`가 시작할 때 사다리 방 천장에 SpotLight 하나를 세운다(유니티 자리·각도·거리·색, 그림자 없음, 밝기 0.02). SensorTests에 개수·자리 검사 2건 추가. 저장한 밝기의 화면은 못 찍음(사진 한도).
  - 편집 rbx_check 실패 0/경고 2 · Play RunAllTests 11종 실패 0(Sensor 59, 나머지 기준선과 같음) · 콘솔 오류 0. 중간에 데이터 경로를 잘못 써서 서버 시작이 멈춘 것을 고쳤다.
  - 복사본 v12 저장.
- **V2:** 근무 물건을 확인하고 3건 고침 — biology 책(임시 상자 대신 맵 책, 주우면 사라짐)·근무일지 외곽선·출입 카드 조준(유니티 `AimedCard` 이식). 열쇠함 카드는 「서 있으면 가려짐」으로 확정.
  - 편집 rbx_check 실패 0/경고 2 · Play RunAllTests 11종 실패 0(숫자는 V1과 같음) · 서버·클라 콘솔 오류 0. 고친 뒤 외곽선은 값으로만 확인.
  - 복사본 v13 저장.
- **V3a:** 서 있는 대역 8가지의 자리·바닥·방향을 확인하고 1건 고침 — 소년과 노란 얼굴 문이 플레이어 대신 유니티 씬이 정한 방향을 본다(MapData에 `Look` 추가). 없던 문이 책장 뒤에 서는 경우는 유니티도 같아 노트에만 적음.
  - 편집 rbx_check 실패 0/경고 2 · Play RunAllTests 11종 실패 0(Sensor 60, 나머지 기준선과 같음) · 서버 콘솔 오류 0. 노란 얼굴은 고친 뒤 값으로만 확인.
  - 복사본 v14 저장.
- **V3b:** 움직이는 연출 확인. 모형 급습·시체 낙하·교탁 옆 사람·원거리 힐끗은 정상, 소등은 화면이 완전히 검음(노트에 적음). 120004 복도 등은 소리 에셋이 없어 미확인, 놀람 얼굴은 좌표로만 확인.
  - 코드·인스턴스 변경이 없어 rbx_check·RunAllTests는 돌리지 않음. 편집 모드에 임시 인스턴스 없음 · 촬영 Play 서버 콘솔 오류 0.
  - 저장 안 함(복사본 v14 그대로).
- **V4:** HUD 글자·배치를 확인하고 1건 고침 — 하루 요약이 오른쪽 목록을 덮던 것(요약이 뜨면 목록을 감춤). 나머지 글자는 잘림·깨짐·태그 노출 없음. 화면 크기는 1131×697 하나만 봄.
  - 편집 rbx_check 실패 0/경고 2 · Play RunAllTests 11종 실패 0(Sensor 60, 기준선 v14와 같음) · 서버·클라 콘솔 오류 0.
  - 복사본 v15 저장.
- **V5a:** 현관·복도·경비실·교실 2곳·사다리 방을 16장으로 순찰. 이상 3건: 막힌 문 판자의 삼각형 빠짐, 경비실 철제 선반 무늬 깨짐(둘 다 감량 탓으로 추정, 고치려면 업로드 필요), 사물함 옆면 무늬(원인 모름). 벽·바닥 구멍은 못 찾음.
  - 코드·인스턴스 변경이 없어 rbx_check·RunAllTests는 돌리지 않음. 편집 모드에 임시 인스턴스 없음, DevLight 꺼짐.
  - 저장 안 함(복사본 v15 그대로).
- **V5b:** 과학실·도서관·화장실·동쪽 복도·체육관을 15장으로 순찰. 이상 1건: 과학실 싱크 2개의 싱크볼 옆면과 수도꼭지가 깨짐(감량 탓으로 추정, 고치려면 업로드 필요). 지하 층은 못 찾았고 위층은 보지 않음.
  - 코드·인스턴스 변경이 없어 rbx_check·RunAllTests는 돌리지 않음. 편집 모드에 임시 인스턴스 없음, DevLight 꺼짐.
  - 저장 안 함(복사본 v15 그대로).
- **V6:** DevLight를 끄고 8곳을 16장으로 찍어 밝기를 쟀다. 찍은 곳은 손전등을 켜면 다 보이고(체육관 먼 벽만 검음), 경비실이 다른 방보다 두 배쯤 밝다. 손전등이 벽을 뚫는지는 결론 못 냄. 경비실은 손전등 끔만 찍음.
  - 코드·인스턴스 변경이 없어 rbx_check·RunAllTests는 돌리지 않음. 편집 모드에 임시 인스턴스 없음, DevLight 꺼짐.
  - 저장 안 함(복사본 v15 그대로).
- **V7:** 문 59개(조각 84개)의 닫힘·열림·시작 자세 겹침을 메시로 재고 9장 찍음. 막힌 문 4개가 살짝 열려 있는데 유니티는 닫아 둔다(이식 누락, 고치지 않고 적음). 큰 겹침은 막힌 문을 억지로 열 때만 생김.
  - 코드·인스턴스 변경이 없어 rbx_check·RunAllTests는 돌리지 않음. 편집 모드에 임시 인스턴스 없음, DevLight 꺼짐.
  - 저장 안 함(복사본 v15 그대로).
- **B4g:** 손전등 끔→켬→끔→켬→반대쪽과 대조 시험을 9장으로 찍음. 켜면 60.7, 끄거나 돌리면 1.8이라 1-3 교실과 과학실 사이 벽은 빛을 못 막는다. 두 벽 사이에 두께 0.1 파트를 넣으면 1.8로 막힘. 원인은 두께 0인 벽 메시로 추정(확정 아님).
  - 코드·인스턴스 변경이 없어 rbx_check·RunAllTests는 돌리지 않음. 편집 모드에 임시 인스턴스 없음, DevLight 꺼짐.
  - 저장 안 함(복사본 v15 그대로).
- **B4h:** 배터리 교체 경합 6가지와 저절로 열린 문(H2) 4가지를 서버 값으로 쟀다. 교체는 새 밤·붙잡힘·재시작에서 취소되지 않는다(버그, 고치지 않고 적음). H2의 신호와 위반은 유니티 코드와 같다.
  - 코드·인스턴스 변경이 없어 rbx_check·RunAllTests는 돌리지 않음. 편집 모드에 임시 인스턴스 없음, DevLight 꺼짐.
  - 저장 안 함(복사본 v15 그대로).
- **B4i:** 못 찍었던 화면을 9장으로 확인. 책·서랍 카드의 외곽선과 안내, 실제 [E] 줍기, 노란 얼굴 문 방향은 정상. 놀람 얼굴은 상자 대역이 화면을 다 덮어 회색으로 보임. 닫힌 1-3 서랍이 거의 안 열리는 문제를 찾음(이식 누락, 고치지 않고 적음).
  - 코드·인스턴스 변경이 없어 rbx_check·RunAllTests는 돌리지 않음. 편집 모드에 임시 인스턴스 없음, DevLight 꺼짐. 촬영 Play 서버·클라 콘솔 오류 0.
  - 저장 안 함(복사본 v15 그대로).

## 결정 기록
- B4i: 단계에 없던 닫힌 서랍 조준을 더 쟀다 — 카드를 찍으려면 서랍을 열어야 하는데 안내가 안 떠서. 유니티 프리팹은 `eval`로 읽기만 했다.
- B4h: 덱에 110002가 없어 판정기를 `AddJudge`로 붙여 쟀다(유니티 개발자 모드에도 있는 방법). 단계에 없던 붙잡힘·재시작도 배터리 쪽만 같이 쟀다 — 원인이 같아서.
- B4g: 단계에 없던 시험(고정한 시험용 빛, 막는 파트)을 4장 더함 — 손전등 코드 탓인지 벽 탓인지 가르려고. Play 클라에만 만들어 끄면서 사라짐.
- V7: 막힌 문 닫기는 작은 수정이지만 단계가 「코드 수정 없음」이라 고치지 않고 노트에 적음.
- V6: 마지막 사진은 경비실 손전등 켬 대신 벽 투과 시험에 썼다 — 단계가 확인하라고 한 항목이라서.
- V4: 요약 상자를 옮기거나 줄이지 않고 목록을 감춤 — 유니티도 밤이 끝나면 근무 화면을 떠난다. 예비 배터리 빈 칸 테두리는 `src` 밖이라 노트에만 적음.
- V3a: 자리 방향은 손으로 적지 않고 생성기(`targets_payload.py`, 유니티 저장소 `Builds/RobloxTest/tools`)가 덤프의 회전에서 뽑게 함. 덤프는 새로 뜨지 않음(씬의 회전과 같음을 `eval`로 확인). 비교용 `export/MapData_v3a_before.luau`가 남아 있음(지워도 됨).
- V2: 열쇠함 카드 자리는 옮기지 않음 — 유니티와 같은 식이라 옮기면 1:1에서 벗어남.
- V1: 사다리 방 빛 밝기 = 유니티 0.25 × 0.08 = 0.02. 화면 평균이 등 끈 교실 2.0, 빛 없는 사다리 방 1.6, 시험용 빛 0.02에서 3.0. 0.006은 화면에 전혀 나타나지 않아 0.02로 정했다(목표보다 조금 밝음).

## 스크린샷
(`- <단계ID> night/shots/<파일> — 무엇이 보이는지`)
- V0 night/shots/V0_1_corridor_end_dummy.jpg — 복도 끝 모형 대역(검은 상자)·EXIT 표지·수칙 목록, 카메라 (-98,11,62)→(-113,8,62), DevLight 켬
- V1 night/shots/V1_1_ladder_before.jpg — 사다리 방, 빛 추가 전, 새 Play, DevLight 끔
- V1 night/shots/V1_2_classroom_lights_off.jpg — 1-3 교실, 등 끔(비교 기준), DevLight 끔
- V1 night/shots/V1_5_classroom_lights_on.jpg — 1-3 교실, 등이 비칠 때(`Brightness`를 바꿨다 되돌린 뒤), DevLight 끔
- V1 night/shots/V1_6_ladder_classroom_light_leak.jpg — 같은 상태의 사다리 방: 교실 등이 벽을 뚫고 비춤, DevLight 끔
- V1 night/shots/V1_7_ladder_test_light_002.jpg — 사다리 방, 교실 등 끔 + 같은 설정의 시험용 빛 0.02(저장한 코드의 빛은 아님), DevLight 끔
- V2 night/shots/V2_1_book_before_temp_box.jpg — 도서관 책상, 고치기 전: 초록 임시 상자와 안내, DevLight 켬
- V2 night/shots/V2_2_book_before_after_pickup.jpg — 고치기 전: 주웠는데 진짜 책이 남음, DevLight 켬
- V2 night/shots/V2_4_science_card_day1.jpg — 과학실 1일차 카드, 고치기 전: 겨눠도 안내 없음, DevLight 켬
- V2 night/shots/V2_5_keybox_prompt.jpg — 경비실 열쇠함 안내와 외곽선(정상), DevLight 켬
- V2 night/shots/V2_7_keybox_card_topdown.jpg — 열쇠함 서랍 속 카드를 거의 바로 위에서 본 것, DevLight 켬
- V2 night/shots/V2_9_book_after_map_mesh.jpg — 고친 뒤 맵의 책(낮은 자세, 안내 없는 순간), DevLight 켬
- V3a night/shots/V3a_2_boy_before_faces_player.jpg — 1-3 교실 소년, 고치기 전: 플레이어 쪽으로 숙임(놀람 얼굴 대역이 겹친 순간), DevLight 켬
- V3a night/shots/V3a_8_boy_after_faces_desk.jpg — 같은 카메라, 고친 뒤: 책상 쪽을 봄(숙이기 전), DevLight 켬
- V3a night/shots/V3a_4_yellow_face_door.jpg — 도서관 정문 문간의 노란 얼굴(방향 고치기 전), DevLight 켬
- V3a night/shots/V3a_5_window_face.jpg — 도서관 블라인드 창 밖의 노란 얼굴(정상), DevLight 켬
- V3a night/shots/V3a_7_tree_corridor.jpg — 복도로 나온 나무(정상), DevLight 켬
- V3a night/shots/V3a_9_phantom_door_behind_bookcase.jpg — 1-3 교실, 없던 문이 책장 뒤에 선 경우(유니티도 같은 식), DevLight 켬
- V3b night/shots/V3b_2_rush_watch.jpg — 복도 끝 모형이 지켜보는 중, 카메라 (-63,9.3,60.5)에서 -X, DevLight 켬
- V3b night/shots/V3b_4_rush_running.jpg — 같은 카메라, 달려오는 모형, DevLight 켬
- V3b night/shots/V3b_5_rush_knockdown.jpg — 몸을 뚫고 간 뒤 뒤로 넘어진 화면, DevLight 켬
- V3b night/shots/V3b_6_corpse_drop.jpg — 사다리 방에 떨어진 시체 대역, DevLight 켬
- V3b night/shots/V3b_7_corpse_runner.jpg — 1-3 교실 교탁 옆 사람, DevLight 켬
- V3b night/shots/V3b_8_glimpse_girl.jpg — 복도 멀리 왼쪽에 선 소녀 대역(원거리 힐끗), DevLight 켬
- V3b night/shots/V3b_9_blackout_all_black.jpg — 과학실 소등 중, HUD 말고 전부 검음(손전등 꺼짐·배터리 0), DevLight 끔
- V3b night/shots/V3b_10_scare_dark_screen.jpg — 화장실 소녀 위반 놀람 무렵, 화면 전체가 짙은 회색(얼굴 대역으로 추정), DevLight 켬
- V4 night/shots/V4_2_lists_blackbar.jpg — 점검 지시·문자·수칙 목록, 검은 줄과 변조된 글(직접 넣은 값), DevLight 켬
- V4 night/shots/V4_3_phone_ring_prompt.jpg — 경비실 전화: 「[임시] 전화벨」, 「[E] 전화 받기」와 외곽선, DevLight 켬
- V4 night/shots/V4_6_report_done_strike.jpg — 과학실 플라스크를 보고한 뒤: 취소선과 「바꾸기」 안내, DevLight 켬
- V4 night/shots/V4_7_summary_before_overlap.jpg — 고치기 전: 하루 요약이 수칙 목록을 덮음, DevLight 켬
- V4 night/shots/V4_8_summary_after.jpg — 고친 뒤: 요약만 보임, DevLight 켬
- V4 night/shots/V4_9_summary_violations_battery.jpg — 시험용 값의 위반 줄, 예비 배터리 1칸 채움과 R 표시, DevLight 켬
- V5a night/shots/V5a_7_corridor_main.jpg — 가운데 복도, 카메라 (-70,11.5,47)에서 +X(정상 대표), DevLight 켬
- V5a night/shots/V5a_10_classroom_1_3.jpg — 1-3 교실, 카메라 (-61,13,14)에서 안쪽(정상 대표), DevLight 켬
- V5a night/shots/V5a_14_security_shelf_locker.jpg — 경비실: 오른쪽 철제 선반과 왼쪽 사물함 옆면의 늘어난 무늬, DevLight 켬
- V5a night/shots/V5a_16_plank_missing_triangle.jpg — 서쪽 복도 막힌 문: 판자 오른쪽 끝 삼각형 빠짐, DevLight 켬
- V5b night/shots/V5b_4_library.jpg — 도서관, 카메라 (66,13.5,92)에서 안쪽(정상 대표), DevLight 켬
- V5b night/shots/V5b_6_toilet.jpg — 화장실, 카메라 (80,12.5,12.5)에서 안쪽(정상 대표), DevLight 켬
- V5b night/shots/V5b_10_gym.jpg — 체육관, 카메라 (34,15,-98)에서 안쪽(정상 대표), DevLight 켬
- V5b night/shots/V5b_14_science_sink_broken.jpg — 과학실 싱크 2개를 위에서: 싱크볼 옆면과 수도꼭지가 빠짐, DevLight 켬
- V6 night/shots/V6_1_classroom_off.jpg — 1-3 교실, 손전등 끔: 등이 비침, DevLight 끔
- V6 night/shots/V6_3_ladder_off.jpg — 사다리 방, 손전등 끔: 목표보다 밝음, DevLight 끔
- V6 night/shots/V6_7_library_off.jpg — 도서관, 손전등 끔: 거의 검고 초록 등만 보임, DevLight 끔
- V6 night/shots/V6_8_library_on.jpg — 같은 카메라, 손전등 켬(정상 대표), DevLight 끔
- V6 night/shots/V6_13_gym_off.jpg — 체육관, 손전등 끔: 거의 검음, DevLight 끔
- V6 night/shots/V6_14_gym_on.jpg — 같은 카메라, 손전등 켬: 가까운 바닥만 밝고 먼 벽은 검음, DevLight 끔
- V6 night/shots/V6_15_security_off.jpg — 경비실, 손전등 끔: 다른 방보다 밝음, DevLight 끔
- V6 night/shots/V6_16_wall_leak_test.jpg — 과학실: 맵 등을 끄고 손전등을 옆 교실에 둔 시험(결론 못 냄), DevLight 끔
- V7 night/shots/V7_2_locker_door_ajar_planks.jpg — 라커룸 막힌 문, 시작 자세: 살짝 열려 판자가 문짝을 뚫음, 카메라 (91,11.5,11)→(97.5,9,4.5), DevLight 켬
- V7 night/shots/V7_5_sealed_door_bookcase.jpg — 동쪽 복도 막힌 문을 `doors true`로 연 것: 기대어 선 책장과 겹침, DevLight 켬
- V7 night/shots/V7_6_science_bookcase_open.jpg — 과학실 책장 문 열림: 왼문이 옆 서류함과 조금 겹침, DevLight 켬
- V7 night/shots/V7_8_sealed_door_tribune.jpg — 가운데 복도 막힌 문을 `doors true`로 연 것: 교탁·책상을 뚫음, DevLight 켬
- V7 night/shots/V7_9_toilet_door_open.jpg — 화장실 문 열림(정상 대표), 카메라 (90,11,10.5)→(85.6,8.5,16.5), DevLight 켬
- B4g night/shots/B4g_3_flash_off.jpg — 과학실, 손전등 끔(맵 등도 끔): 거의 검음, DevLight 끔
- B4g night/shots/B4g_4_flash_on_leak.jpg — 같은 카메라, 옆 교실에서 과학실 쪽으로 손전등 켬: 방 전체가 보임, DevLight 끔
- B4g night/shots/B4g_5_flash_reversed.jpg — 같은 카메라, 손전등을 반대쪽으로 돌림: 거의 검음, DevLight 끔
- B4g night/shots/B4g_9_thin_blocker.jpg — 시험용 빛을 과학실 쪽으로 켜고 두 벽 사이에 두께 0.1 파트를 넣음: 거의 검음, DevLight 끔
- B4i night/shots/B4i_1_book_outline_prompt.jpg — 도서관 책상 위 biology 책: 외곽선과 「[E] biology 책 줍기」, DevLight 켬
- B4i night/shots/B4i_2_book_after_e_key.jpg — 같은 자리, 실제 [E]를 누른 뒤: 책이 사라지고 습득 문자, DevLight 켬
- B4i night/shots/B4i_4_drawer_card_outline.jpg — 1-3 교탁의 열린 서랍 속 출입 카드: 외곽선과 안내, DevLight 켬
- B4i night/shots/B4i_5_yellow_face_front.jpg — 도서관 정문 문간의 노란 얼굴(고친 뒤, 정면), DevLight 켬
- B4i night/shots/B4i_7_yellow_face_oblique.jpg — 비스듬히 본 노란 얼굴: 플레이어 쪽으로 돌지 않음(왼쪽은 문틀에 가림), DevLight 켬
- B4i night/shots/B4i_8_scare_face_fills_screen.jpg — 화장실 소녀 위반 놀람: 상자 대역이 화면을 다 덮어 짙은 회색, DevLight 켬

## 인스턴스 변경
(src 밖, 플레이스에만 있는 변경: 경로와 이유. 실패해서 되돌렸으면 그 사실도)
