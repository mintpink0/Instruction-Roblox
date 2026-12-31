import io
p="G:/Instruction-Roblox/Instruction-Roblox/src/client/Controllers/OddWater.luau"
s=io.open(p,encoding="utf-8").read()
for a,b in [("local THICKNESS = 0.02\n","local THICKNESS = 0.002 -- 더 두꺼우면 옆면이 비쳐 이음매가 줄무늬로 보인다\n"),
("local EDGES = 28","local EDGES = 40"),
("0.5 * math.noise(x * 3.5, z * 3.5 + seed, seed)","0.3 * math.noise(x * 2.2, z * 2.2 + seed, seed)")]:
    assert s.count(a)==1,a
    s=s.replace(a,b)
io.open(p,"w",encoding="utf-8",newline="").write(s)
