# TB1 태블릿 자료 덤프와 조사 (2026-12-30, 메인 v186)

## 1. 자료
- `src/shared/Shared/TabletData.luau`(생성 파일). 아직 쓰는 코드는 없다.
- 덤프: 유니티 저장소 `Builds/RobloxTest/tools/nightduty_rbx_tablet.cs`(읽기 전용, 자료까지 한 번에 만든다) → `export/TabletData.luau` → `src/shared/Shared/`로 복사.
- `PlayScene`이 열려 있어 **씬에 저장된 값**을 읽었다(`HUD_Tablet`, 원본 프리팹은 `HUD_Tablet_ver2`). 씬은 바뀌지 않았고 유니티 콘솔 오류는 0이다.
- 코드 기본값과 씬 값이 다른 예: `visibleLines` 9 → 13, `lookFollow` 6 → 8, 내린 자세. 코드 기본값을 보고 옮기지 말고 `TabletData`를 쓴다.
- `TabletZoom`·`TabletBridge`·`TabletIntroCallout`·`TabletGlyphGlitch`는 씬에 없고 실행 중에 만들어지므로 코드 값을 읽었다. 문구는 소스의 `Loc.T` 14개를 모두 읽었는지 세고, 다르면 덤프가 멈춘다.
- 확인: 든 자세·내린 자세에서 화면 판의 두 모서리를 유니티와 Roblox에서 각각 계산해 비교했다. 4점 모두 0.01mm 안에서 같다.

### 단위
- `Pose.*`·`Case`·`Plate`는 Roblox 축의 stud다. 화면은 태블릿의 +Z(카메라 쪽)를 본다.
- `Layout`은 화면 판 왼쪽 위가 (0, 0)이고 판 크기는 75×125다. `Hint`는 실행 중에 옮겨지는 자리(탭 줄 오른쪽)로 적었다.
- `Sway`·`Alarm`의 거리는 m, 각도는 유니티 축의 도다. Roblox로 옮길 때 z 거리와 x·y 회전의 부호를 뒤집는다.

## 2. 단계 줄과 다른 점 (유니티의 지금 코드를 따른다)
| 단계 | 단계 줄 | 유니티 코드 |
|---|---|---|
| TB5 | 위반 때의 지지직과 진동음 | **나지 않는다.** `NightRun.ShowViolationStain`이 꺼져 있어 `OnFinalRuleSettled`가 바로 끝난다(`Glitch.ViolationShown = false`) |
| TB5 | 메시지 탭을 확대해서 보면 읽음 처리 | **확대하지 않아도** 된다. `TabletAlarm.IsReading`은 「들고 있고 메시지 탭」만 보는데 태블릿은 늘 들려 있다 |
| TB4 | (확대 중 조작처럼 읽힘) | Tab과 휠·↑↓도 든 상태에서 듣는다(`TabletDocument.Update`는 `IsOpened`만 본다) |
| TB2 | 근무 지시·답장 | 완료 답장은 문자로 넣지 않고 지시 문자에 취소선만 긋는다. 미완료 답장은 새 문자다 |
| TB6 | 글자가 잠깐 바뀜 | 1초다(주석의 0.3초는 옛 값). 소리 함수 `PlaySound`는 있지만 아무도 부르지 않는다 |

## 3. 클래스별로 옮길 것과 뺄 것
### TabletMessageList + TabletBridge → TB2 (서버)
- 옮긴다: `Add`(같은 ID면 본문만 고치고 받은 시각은 그대로), `Remove`, `SyncOrders`, `OnDutySent`, `RemoveRewoundDuties`, `OnHourStruck`, `OnMessageSent`, `OnParadoxEnded`.
- 점검 지시 한 통의 본문은 `NightRun.OrderMessage`: 항목마다 `TabletLine` 한 줄, 보고한 줄만 취소선.
- 완료 취소선 아래에는 `CoreData`의 `TrustLine`이 답장 본문에 있을 때만 그 줄을 붙인다. Roblox `DutySent`의 완료 신호는 유도 문자일 때 본문이 `"-"`이고, 지금 `NightService`는 이것을 버린다.
- 정시 알림의 받은 시각은 「지금」이 아니라 `시 × 60`분이다. 같은 시의 옛 알림은 지우고 새로 넣는다. 본문은 `TabletData.HourText`.
- 역설이 끝나면 지우는 것은 `ParadoxId == "paradox." .. CardId`인 문자뿐이고, 지지직이 시작되고 0.45초 뒤에 지운다. 회피 불가 문자(`unavoidable.*`)와 답장은 남는다.
- 새 밤에는 씬을 새로 열어 목록이 빈다. 점검표 한 통(`SyncChecklist`)은 순차 지시에서는 쓰지 않으므로 뺀다.
- 뺀다: 언어 전환(`_live`·`OnLanguageChanged`), 피날레 분기, `TabletMessageEvents`와 그 CSV(경비실 노크 등 연출용).

### PlayerTablet + TabletDocument + ViewmodelSway → TB3
- 옮긴다: 든 자세, 글 칸 12개, 수칙·메시지 본문 서식, 스크롤바, 호흡·시선 지연·걸음 흔들림.
- 서식: 수칙은 `번호. 본문`, 메시지는 `시각  본문`(최신순)이고 항목 사이에 빈 줄이 하나 있다. 수칙의 `HowTo` 줄은 지금 채우는 카드가 있는지 보지 않았다.
- 유니티의 `<color=#…>`는 Roblox RichText의 `<font color="#…">`로 바꾼다. `<s>`·`<b>`는 같다.
- 상태바는 이미 있는 `BatteryRules.StatusText(TabletData.Text.signal, 충전, 예비)`를 쓴다.
- 유니티는 놀람(`ViolationScare`)과 사망 컷신 동안 태블릿을 끈다. 다시 켜지면 수칙 탭의 맨 위로 돌아간다(`OnEnable`).
- 계약서·하루 요약에서 숨는지는 확인하지 못했다(TB3에서 본다).
- 뺀다: 손 모델, 내리고 올리는 동작(늘 들고 있음), CCTV 동안 내리기.

### TabletZoom + TabletLimit → TB4
- 확대 목표는 `EnsureZoomPose`: 판이 정면을 보고, 판 중심이 시선 위에 있고, 거리 = max(판 높이/2 ÷ tan(세로 시야각/2), 판 폭/2 ÷ tan(가로 시야각/2)) ÷ `Fill`. 판은 태블릿에 대해 돌아가 있지 않아 확대 회전은 없음(항등)이다.
- 넘어가는 시간은 SmoothDamp(`ZoomSeconds` × 0.45), 곡선은 SmoothStep. 확대 중에는 흔들림 세 가지를 끈다.
- 「읽는 중」(`Reading`)은 넘어가는 정도가 아니라 **목표값**이다. G4 판정과 응시 기준점은 우클릭하는 순간 바뀐다. 이동 속도만 진행도(`ZoomAmount`)를 따른다.
- 연출 중(`Tension.Busy`)에는 확대만 풀리고 다시 확대할 수 없다. 시간 제한은 없다.
- 읽는 중에 막히는 것(코드에서 `TabletRaised`·`Reading`을 보는 곳): 카드 물건, 근무 일지, 줍기, 역설 유인물, 전화 두 종류, CCTV.
- 문(`DoorRelay`)·점검 Z/X(`InspectionSensor`)·손전등·배터리(R, 칸, 책상)는 이 값을 보지 않는다. 지금 Roblox의 `ClientState`는 확대 중 상호작용을 모두 막으므로 TB4에서 맞춘다.

### TabletAlarm + TabletGlitch → TB5
- 메시지 탭을 보는 중에 온 문자는 알람 없이 같은 소리를 한 번만 낸다. 그 문자는 안 읽음으로 남아, 다른 탭으로 넘어가면 「메시지 ●」가 강조된다(읽음 처리는 탭을 **넘겨서 들어갈 때**만 한다).
- 알람은 메시지 탭을 볼 때까지 소리가 반복되고, 0.5초 떨고 2.5초 쉰다. 글자는 상태바 왼쪽에서 0.7초 주기로 깜빡인다.
- 안전한 읽기는 약한 지지직과 `tablet.buzz`, 변조된 줄이 있는 밤에 처음 확대할 때는 `tablet.corrupt`와 0.5초 지지직이다.
- 씬의 처음 지지직 세기는 0이 아니라 0.062다. 첫 사건이 끝나면 0이 되고 그 뒤로는 0이다.
- 수칙 글이 바뀌거나(안전한 읽기·재시작 포함) 다시 읽으면 스크롤이 맨 위로 간다. 문자가 오면 스크롤은 그대로다.
- `DirectionSounds`에는 태블릿 키가 하나도 없다. 키를 불러도 소리가 나지 않는 것이 지금은 정상이다. 유니티 알람 소리는 표가 아니라 컴포넌트에 직접 꽂혀 있어 키 이름을 새로 정해야 한다.

### TabletIntroCallout + TabletGlyphGlitch → TB6
- 안내가 끝나는 조건: 태블릿을 내림, 붙잡힘, 1일차가 아님, 확대를 10초 안에 못 함. **떠 있는 동안에는 시간 제한이 없다.**
- 안내 동안 `HoldStartUntilReleased`가 60초 상한과 경비실 나서기를 모두 무시한다. Roblox `NightRun`에는 이 붙듦이 없다(`StartHeld`와 60초 상한만 있음). 클라가 알리지 않아도 밤이 멈추지 않게 하려면 유니티에 없는 서버 쪽 한도가 필요하다.
- 안내 동안에는 조작 안내와 책상 손전등 안내도 숨긴다.
- 글자 깨짐은 신뢰 구간 1부터다. 간격은 구간 안 진행도에 따라 `From`에서 `To`로 직선으로 줄고, 글자 수는 구간 2·3은 진행도 0.5에서 바뀌고 구간 4는 `6 + 반올림(2 × 진행도)`다.

## 4. TB3에서 먼저 볼 것
- **시야각이 다르다.** 유니티 50°, Roblox Play 70°다. 같은 자세로 들면 태블릿이 작고 가운데로 몰린다.

| 든 자세의 화면 판(16:9, 계산값) | 가로 | 세로(0 = 위) |
|---|---|---|
| 유니티 50° | 0.119~0.229 | 0.535~0.933 |
| Roblox 70°, 그대로 | 0.247~0.320 | 0.523~0.788 |

- 크기와 자리를 유니티처럼 보이게 하려면 카메라 기준 가로·세로를 `tan 35° ÷ tan 25°`(약 1.50)배로 키운다. 태블릿이 돌아가 있어 완전히 같지는 않다. 확대 자세는 시야각으로 거리를 구하므로 영향이 없다.
- 유니티는 태블릿을 따로 그려 벽에 묻히지 않는다. Roblox에는 그런 카메라가 없으니, 벽에 바짝 섰을 때 묻히는지 본다. 카메라를 중심으로 자리와 크기를 같은 비율로 줄이면 모습은 그대로이고 덜 묻힌다.
- 화면 판은 몸통 상자 앞면보다 0.006 stud만 앞에 있다. 겹쳐 깜빡이면 글 판을 상자 면에 바로 붙인다.
- 몸체 밝기는 유니티에서 주변 빛을 따라가고(`ViewmodelLighting`, 가장 어두울 때 0.12), 화면과 글자는 빛을 받지 않는다.
- 유니티 글꼴은 Pretendard다. `Em`과 `LineStep`을 따로 적었으니 Roblox 글꼴의 줄 높이를 재서 `TextSize`와 `LineHeight`를 맞춘다. 본문 한 줄에는 한글이 띄어쓰기 없이 21자 들어간다(64.5 ÷ 2.982).

## 5. 검사
- 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 12종 실패 0(개수는 v185와 같음), 서버·클라 콘솔 오류 0. 화면은 바꾸지 않았고 사진은 없다.
