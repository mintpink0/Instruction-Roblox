# RI1: fix4_01.glb를 다시 읽어 조각별 삼각형·UV·법선·텍스처·크기를 확인한다(읽기만).
import io, json, struct, sys
import numpy as np
from PIL import Image

glb, plc, v2 = sys.argv[1:4]
raw = open(glb, "rb").read()
magic, ver, total = struct.unpack_from("<III", raw, 0)
jl, jt = struct.unpack_from("<II", raw, 12)
js = json.loads(raw[20:20 + jl])
bl, bt = struct.unpack_from("<II", raw, 20 + jl)
buf = raw[28 + jl:28 + jl + bl]
print("magic", hex(magic), "ver", ver, "길이 일치", total == len(raw), "buffer 일치", js["buffers"][0]["byteLength"] == len(buf))

CT = {5126: "<f4", 5125: "<u4"}
NC = {"VEC3": 3, "VEC2": 2, "SCALAR": 1}

def acc(i):
    a = js["accessors"][i]
    v = js["bufferViews"][a["bufferView"]]
    n = NC[a["type"]]
    return np.frombuffer(buf, CT[a["componentType"]], a["count"] * n, v["byteOffset"]).reshape(-1, n), a

def img(t):
    im = js["images"][js["textures"][t]["source"]]
    v = js["bufferViews"][im["bufferView"]]
    p = Image.open(io.BytesIO(buf[v["byteOffset"]:v["byteOffset"] + v["byteLength"]]))
    p.load()
    return p

new = json.load(open(plc, encoding="utf-8"))
old = json.load(open(v2, encoding="utf-8"))
key = lambda n: n.split("_", 1)[1]
insts = {}
for r in new["inst"]:
    insts[r[0]] = insts.get(r[0], 0) + 1
byname = {p["name"]: p for p in new["pieces"]}
tot = 0
for m in js["meshes"]:
    pr = m["primitives"][0]
    P, a = acc(pr["attributes"]["POSITION"])
    N, _ = acc(pr["attributes"]["NORMAL"])
    U, _ = acc(pr["attributes"]["TEXCOORD_0"])
    I = acc(pr["indices"])[0].reshape(-1, 3)
    mat = js["materials"][pr["material"]]
    tot += len(I)
    L = np.linalg.norm(N, axis=1)
    A, B, C = P[I[:, 0]], P[I[:, 1]], P[I[:, 2]]
    fn = np.cross(B - A, C - A)
    ok = np.linalg.norm(fn, axis=1) > 0
    face = (np.einsum("ij,ij->i", fn, N[I].mean(1)) > 0)[ok].mean()
    ua, ub, uc = U[I[:, 0]], U[I[:, 1]], U[I[:, 2]]
    uvarea = np.abs((ub - ua)[:, 0] * (uc - ua)[:, 1] - (ub - ua)[:, 1] * (uc - ua)[:, 0])
    size = P.max(0) - P.min(0)
    p = byname[m["name"]]
    print(f"\n{m['name']} 재질 {mat['name']} x{insts.get(p['id'])}")
    print(f"  tri {len(I)} (json {p['tris']}) 정점 {len(P)} 색인최대 {I.max()} 유한 {np.isfinite(P).all() and np.isfinite(U).all()}")
    print(f"  법선길이 {L.min():.3f}~{L.max():.3f} 앞면=법선 {face:.3f} UV {U.min(0).round(3)}~{U.max(0).round(3)} UV면적0 {(uvarea <= 1e-12).sum()} 면적0삼각형 {(~ok).sum()}")
    print(f"  크기 {size.round(5)} 가운데 {((P.max(0) + P.min(0)) / 2).round(5)} minmax오차 {np.abs(np.array(a['max']) - P.max(0)).max():.1e}")
    cand = [o for o in old["pieces"] if key(o["name"]) == key(m["name"])]
    if cand:
        o = min(cand, key=lambda o: np.abs(np.array(o["c"]) - np.array(p["c"])).sum() + np.abs(np.array(o["s"]) - np.array(p["s"])).sum())
        r = size / np.maximum(np.array(o["s"]), 1e-9)
        print(f"  옛 {o['name']} tri {o['tris']} 크기 {o['s']} 비율 {r.round(3)} 옛 가운데 {o['c']}")
    pbr = mat["pbrMetallicRoughness"]
    tx = {"색": pbr.get("baseColorTexture"), "금속거칠기": pbr.get("metallicRoughnessTexture"), "법선": mat.get("normalTexture")}
    print("  " + " / ".join(f"{k} {img(t['index']).size if t else '없음'}" for k, t in tx.items()), "baseColor", pbr["baseColorFactor"], "metal", pbr["metallicFactor"], "rough", pbr["roughnessFactor"], mat["alphaMode"], "ds", mat.get("doubleSided"))
print("\n합계 tri", tot, "조각", len(js["meshes"]), "바이트", len(raw))
