import io
p="G:/Instruction-Roblox/Instruction-Roblox/src/client/Controllers/OddWater.luau"
s=io.open(p,encoding="utf-8").read()
def r(a,b):
    global s
    assert s.count(a)==1,a
    s=s.replace(a,b)
r('local DROP_TEXTURE','local PlayerRules = require(ReplicatedStorage.Shared.Config.PlayerRules)\n\nlocal DROP_TEXTURE')
r('''			local off = feet - d.Zone.At
			if math.abs(off.X) <= d.Zone.Size.X / 2 and math.abs(off.Z) <= d.Zone.Size.Z / 2 and''','''			local off, reach = feet - d.Zone.At, d.Zone.Size / 2 + Vector3.one * PlayerRules.BodyRadius -- 몸이 구역에 닿으면
			if math.abs(off.X) <= reach.X and math.abs(off.Z) <= reach.Z and''')
r('math.abs(off.Y) <= d.Zone.Size.Y / 2','math.abs(off.Y) <= reach.Y')
r('step(dt, feet)','step(dt, body)')
s=s.replace('function(dt, feet)','function(dt, body)').replace('function(_, feet)','function(_, body)').replace('feet - d.','body - d.')
r('''		local body = character and character:FindFirstChild("HumanoidRootPart")
		if not body then return end
		for _, item in items do item.step(dt, body.Position) end''','''		local part = character and character:FindFirstChild("HumanoidRootPart")
		if not part then return end
		for _, item in items do item.step(dt, part.Position) end''')
io.open(p,"w",encoding="utf-8",newline="").write(s)
