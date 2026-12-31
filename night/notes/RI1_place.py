# RI1: 배치 자료로 새 파트의 크기·위치를 셈하고, 옛 식이 지금 맵 위치(잰 값)와 맞는지 본다(읽기만).
import json, sys
import numpy as np
sys.stdout.reconfigure(encoding="utf-8")
new = json.load(open(sys.argv[1], encoding="utf-8"))
old = json.load(open(sys.argv[2], encoding="utf-8"))

def rot(q, v):
    u, w = np.array(q[:3]), q[3]
    return v + 2 * np.cross(u, np.cross(u, v) + w * v)

def place(d, p):
    out = []
    for r in d["inst"]:
        if r[0] == p["id"]:
            s = np.array(r[8:11])
            out.append((np.array(r[1:4]) + rot(r[4:8], np.array(p["c"]) * s), np.array(p["s"]) * s, np.array(r[1:4])))
    return out

# 2026-12-31 편집 모드에서 잰 지금 위치
real = {"P440": [(-46.08138, 7.90589, 67.40436), (-50.15988, 10.16303, 67.51866)],
        "P314": [(-55.93608, 8.81729, 64.94572), (-56.14317, 8.81729, 63.13142), (-55.88248, 8.81729, 66.96002), (-41.82292, 8.81729, 56.8316), (-45.69792, 8.81729, 56.8316), (-43.68001, 8.81729, 56.8316)],
        "P354": [(-38.3727, 8.63929, 56.12845), (-34.0977, 8.63929, 56.12845), (-110.0334, 26.53571, 56.16414), (-38.3727, 8.63929, 56.12845)],
        "P262": [(-106.23212, 6.62618, 41.85172), (-109.46071, 6.62618, 41.85172)]}
pair = {"X007": "P150", "X001": "P354", "X000": "P314", "X008": "P440", "X004": "P264", "X006": "P266", "X005": "P265", "X003": "P263", "X002": "P262"}
for x, pid in sorted(pair.items()):
    pn = next(p for p in new["pieces"] if p["name"].startswith(x))
    po = next(p for p in old["pieces"] if p["name"].startswith(pid))
    a, b = place(new, pn), place(old, po)
    print(f"{x} <- {pid}: 새 {len(a)}개, 옛 {len(b)}개")
    off = None
    if pid in real:
        # 유니티 -> 맵 평행이동을 모든 짝에서 찾는다
        for R in real[pid]:
            d = [np.array(R) - o[0] for o in b]
            print("   맵-옛식", " ".join(str(v.round(3)) for v in d if abs(v[1]) < 3))
    for A in a:
        B = min(b, key=lambda o: np.linalg.norm(o[2] - A[2]))
        print(f"   새 크기 {A[1].round(3)} 옛 {B[1].round(3)} 새-옛 위치 {(A[0] - B[0]).round(3)} 새 식 위치 {A[0].round(2)}")
