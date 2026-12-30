# PT2 조사용: 유니티 프리팹·씬 YAML에서 UI 자리·글자·색을 줄로 뽑는다(읽기 전용).
import re, sys
sys.stdout.reconfigure(encoding="utf-8")


def g(p, b, df=""):
    m = re.search(p, b)
    return m[1] if m else df


KEYS = ("m_text", "m_fontSize", "m_enableAutoSizing", "m_fontColor", "m_HorizontalAlignment", "m_VerticalAlignment", "m_Color", "m_Sprite",
        "m_Spacing", "m_ReferenceResolution", "m_MatchWidthOrHeight", "m_ChildAlignment", "m_Alpha", "m_fontStyle", "m_lineSpacing")
for path in sys.argv[1:]:
    print("=====", path)
    t = open(path, encoding="utf-8-sig").read()
    d = {m[2]: (m[1], m[4]) for m in re.finditer(r"^--- !u!(\d+) &(-?\d+)( stripped)?\n(.*?)(?=^--- |\Z)", t, re.S | re.M)}
    comp = {}
    for i, (c, b) in d.items():
        if c in ("114", "225"):
            comp.setdefault(g(r"m_GameObject: \{fileID: (-?\d+)", b), []).append(b)

    def show(rid, dep):
        b = d[rid][1]
        go = g(r"m_GameObject: \{fileID: (-?\d+)", b)
        G = d[go][1]
        print(" " * dep + g(r"m_Name: (.*)", G), "act=" + g(r"m_IsActive: (\d)", G),
              *[g(k + r": (\{.*?\})", b).replace(" ", "") for k in ("m_AnchorMin", "m_AnchorMax", "m_AnchoredPosition", "m_SizeDelta", "m_Pivot")])
        for x in comp.get(go, []):
            s = []
            for k in KEYS:
                m = re.search(r"^  " + k + r": (.*(?:\n    \S.*)*)", x, re.M)
                if m:
                    s.append(k + "=" + m[1].replace("\n", " ")[:260])
            if re.search("strikeDuration|dayFormat|fadeOutDuration|panelSwitchDuration", x):
                s.append(x)
            if s:
                print(" " * dep + "  >", " | ".join(s))
        ch = re.search(r"m_Children:((?:\n  - \{fileID: -?\d+\})*)", b)
        for r in re.findall(r"fileID: (-?\d+)", ch[1] if ch else ""):
            if r in d and "m_GameObject" in d[r][1]:
                show(r, dep + 1)

    for i, (c, b) in d.items():
        if c == "224" and "m_Father: {fileID: 0}" in b and "m_GameObject" in b:
            show(i, 0)
        elif c == "4" and "m_Father: {fileID: 0}" in b and "m_GameObject" in b:
            show(i, 0)
        elif c == "1001":
            print("INST", g(r"m_SourcePrefab: (.*)", b))
            for m in re.finditer(r"propertyPath: (.*)\n\s+value: (.*)", b):
                if not re.search("Rotation|m_LocalPosition", m[1]):
                    print("  ", m[1], m[2])
