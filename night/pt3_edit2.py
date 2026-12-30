import io
R='G:/Instruction-Roblox/Instruction-Roblox/src/'
for f,a,b in [('server/Services/SensorService.luau','part.ExtentsSize / 2','part.Size / 2'),('tests/RbxCheck.luau','"DirectionRuntime", "DirectionLocal" }','"DirectionRuntime", "DirectionLocal", "MovedProps" }')]:
    s=io.open(R+f,encoding='utf-8',newline='').read(); assert s.count(a)==1,f
    io.open(R+f,'w',encoding='utf-8',newline='').write(s.replace(a,b))
