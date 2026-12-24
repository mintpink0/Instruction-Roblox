# U1에서 기록을 고친 일회용 스크립트. 지워도 된다.
def sub(path, pairs):
    s = open(path, encoding="utf8", newline="").read()
    nl = "\r\n" if "\r\n" in s else "\n"
    for a, b in pairs:
        a, b = a.replace("\n", nl), b.replace("\n", nl)
        assert s.count(a) == 1, (path, s.count(a), a[:50])
        s = s.replace(a, b)
    open(path, "w", encoding="utf8", newline="").write(s)

sub("docs/로블록스_맵포팅_변경기록.md", [
    ("몹 모델 파일 8개는 업로드 승인 대기(야간 M1, 목록 `night/notes/M1.md`). 붙이는 코드는 완료(야간 M2, v22), 올린 뒤 할 일은 `night/notes/M2.md`,",
     "몹 모델 8개는 올려서 대역에 붙임(야간 U1, v23, 결과 `night/notes/U1.md`) — 게임 조명에서의 모습과 시체 머리 방향은 사용자 확인 필요,"),
    ("**복사본 마지막 저장:** **v22** (2026-12-24 야간 M2:",
     "**복사본 마지막 저장:** **v23** (2026-12-24 야간 U1: 몹 모델 8개 `ReplicatedStorage.StandInModels`, 여러 메시 모델의 자리 고침. 편집 rbx_check 실패 0/경고 2 · RunAllTests 12종 실패 0). 이전 v22 (2026-12-24 야간 M2:"),
    ("없음(2026-12-24 v22 저장 기준)", "없음(2026-12-24 v23 저장 기준)"),
])
sub("docs/복사본_메인_이관.md", [
    ("| 속성 `Enabled = true` | `PlaceSteps` `interactable.enabled` | 안 함 |\n",
     "| 속성 `Enabled = true` | `PlaceSteps` `interactable.enabled` | 안 함 |\n| 2026-12-24 (복사본 v23) | `ReplicatedStorage.StandInModels`(모델 8개) | 올린 몹 모델. 에셋 ID는 모델의 `AssetId` 속성 | 폴더째 붙여넣기 | 안 함 |\n"),
])
sub("docs/place_manifest_copy.txt", [
    ("ReplicatedStorage.Shared | 20 | c764bbb8\n", "ReplicatedStorage.Shared | 20 | c764bbb8\nReplicatedStorage.StandInModels | 2014 | 58f0a6db\n"),
])
p = "docs/변경기록_로그_2026-12_P3.md"
s = open(p, encoding="utf8", newline="").read()
nl = "\r\n" if "\r\n" in s else "\n"
add = ["- 야간 U1 올린 몹 모델 확인(2026-12-24): 메시가 여러 개인 모델(duck·girl·tree)은 업로드 때 생긴 투명한 `RootPart`가 크기·자리 계산에 섞여 틀어졌다.",
       "- 조치: `StandInModel`이 MeshPart로만 재고 Motor6D에 매달린 메시는 따로 용접하지 않음, DirectionFx 119(+7). 모델 8개는 GLB와 크기·방향이 같음. 게임 조명 모습은 미확인(`night/notes/U1.md`).",
       "- 저장: 복사본 v23(`ReplicatedStorage.StandInModels` 추가)."]
open(p, "w", encoding="utf8", newline="").write(s.rstrip("\r\n") + nl + nl.join(add) + nl)

n = "night/NIGHT_STATE.md"
sub(n, [
    ("- [ ] U1 ", "- [x] U1 "),
    ("(각 단계 끝에 다음 단계용 5줄 이내. 다음 실행은 이것부터 읽는다)\n",
     "(각 단계 끝에 다음 단계용 5줄 이내. 다음 실행은 이것부터 읽는다)\n"
     "- **U1(2026-12-24) → F1·F2:** `StandInModels`에 모델 8개가 모두 있는 것이 정상이다(v23 저장). 저장 전에 개수 8만 보면 된다. 비교할 기준선은 v23이다.\n"
     "- U1: 손전등과 등이 켜져 있어도 사진이 거의 검게 나왔다(바닥·벽 포함, 5fps, 새 Play에서 약 25초 대기). 원인 미확인. F1은 DevLight를 켜고 찍는다.\n"
     "- U1: 대역은 서버에서 `Remotes.Direction:FireClient(p,\"spawn\",{id=,standIn=,cframe=,scale=1})`로 바로 세운다. 공중(y=300)에 임시 바닥을 두면 가림 없이 볼 수 있다. 몸은 `대역.Visual`, 이동은 `PrimaryPart`(Body).\n"
     "- U1: 콘솔에 `Failed to upload TexturePack`(429)이 뜬다. v22 때는 없던 오류이고 원인은 확인하지 않았다. 오류 수를 볼 때 따로 센다.\n"
     "- U1: `night/_u1.py`는 기록용 일회 스크립트다. 삭제가 금지라 남겼다.\n"),
    ("(단계마다 3줄: 무엇을 했나 / 테스트·rbx_check / 저장 버전)\n",
     "(단계마다 3줄: 무엇을 했나 / 테스트·rbx_check / 저장 버전)\n"
     "- **U1:** 올린 모델 8개를 GLB·이름 13개로 대조하고, 여러 메시 모델의 자리를 틀던 `StandInModel` 계산을 고쳤다. 뺀 모델 없음. 게임 조명 모습은 사진이 검어 확인하지 못했다. 표는 `night/notes/U1.md`.\n"
     "  - 편집 rbx_check 실패 0/경고 2(같은 2건) · RunAllTests 12종 실패 0(DirectionFx 112 → 119, 나머지 확인). 콘솔 오류는 TexturePack 429 하나.\n"
     "  - 저장: 복사본 v23.\n"),
    ("## 결정 기록\n",
     "## 결정 기록\n"
     "- U1: 게임 조명 사진을 못 얻었지만 저장했다. 바닥·벽도 함께 어두워 모델만의 문제로 보이지 않았고, 저장 조건인 검사는 모두 통과했다.\n"
     "- U1: 시체는 발이 플레이어 쪽이다. 유니티 회전 계산과 같고 주석과는 다르다 → 어느 쪽이 맞는지 사용자 결정.\n"),
    ("(`- <단계ID> night/shots/<파일> — 무엇이 보이는지`)\n",
     "(`- <단계ID> night/shots/<파일> — 무엇이 보이는지`)\n"
     "- U1 night/shots/U1_1_row_front_a.jpg — 모형·검은 남자 3·소년 2·다리, 공중 임시 바닥(빨간 판은 천장 자리), DevLight 켬\n"
     "- U1 night/shots/U1_2_row_front_b.jpg — 시체·노란 얼굴 2·소녀 2·나무, 같은 자리, DevLight 켬\n"
     "- U1 night/shots/U1_4_tree_roots_back.jpg — 나무 뿌리 뒤쪽 가까이, DevLight 켬\n"
     "- U1 night/shots/U1_5_tree_scales.jpg — 나무 배율 0.6·0.25·1, DevLight 켬\n"
     "- U1 night/shots/U1_6_corpse_feet_to_player.jpg — 교실에 떨어진 시체, 발이 플레이어 쪽, DevLight 켬\n"
     "- U1 night/shots/U1_9_girl_hair_back.jpg — 소녀 머리카락 뒤쪽, 등에 검은 면, DevLight 켬\n"
     "- U1 night/shots/U1_10_game_light_dark.jpg — 복도 대역 4개, 손전등 켬인데 거의 검음(문제 장면), DevLight 끔\n"),
])
s = open(n, encoding="utf8", newline="").read()
nl = "\r\n" if "\r\n" in s else "\n"
s = s.rstrip("\r\n") + nl + "- U1: `ReplicatedStorage.StandInModels`(모델 8개, 인스턴스 2,014개) 저장 — 낮에 올린 몹 모델. 이관 장부 3절과 매니페스트에 적음." + nl
i = "## 인계 메모"
s = s.replace(i, "- **복사본 v23(2026-12-24, U1 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 12종 실패 0(DirectionFx 119, Battery 376, Paradox 529). F1·F2는 이 줄과 비교한다." + nl + nl + i, 1)
open(n, "w", encoding="utf8", newline="").write(s)
print("ok")
