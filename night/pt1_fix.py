# PT1에서 한 번 쓴 임시 스크립트: 투명한 카드가 화면에 남는 것을 고친다.
from pathlib import Path

p = Path("G:/Instruction-Roblox/Instruction-Roblox/src/client/Controllers/CaptureController.luau")
t = p.read_bytes().decode("utf-8")
for a, b in [
    ("\tcard.GroupTransparency = 1\n\tcard.Parent = gui\n", "\tcard.GroupTransparency = 1\n\tcard.Visible = false\n\tcard.Parent = gui\n"),
    ("local function clearShake()",
     "-- CanvasGroup은 완전히 투명해도 지난 그림이 화면에 남을 때가 있어(Play에서 확인) 0이면 끈다.\nlocal function setCard(alpha)\n\tcard.GroupTransparency = 1 - alpha\n\tcard.Visible = alpha > 0\nend\n\nlocal function clearShake()"),
    ("\tblack.BackgroundTransparency = 1\n\tcard.GroupTransparency = 1\n\tgui.Enabled = false\n", "\tblack.BackgroundTransparency = 1\n\tsetCard(0)\n\tgui.Enabled = false\n"),
    ("\t\tcard.GroupTransparency = 1\n\t\tresumeSounds()\n", "\t\tsetCard(0)\n\t\tresumeSounds()\n"),
    ("\t\tcard.GroupTransparency = 1 - k\n", "\t\tsetCard(k)\n"),
    ("\t\tcard.GroupTransparency = k\n", "\t\tsetCard(1 - k)\n"),
]:
    assert t.count(a) == 1, a
    t = t.replace(a, b)
p.write_bytes(t.encode("utf-8"))
print("ok")
