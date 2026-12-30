import io
R='G:/Instruction-Roblox/Instruction-Roblox/src/'
def ed(f,prs):
    s=io.open(R+f,encoding='utf-8',newline='').read()
    crlf='\r\n' in s
    for a,b in prs:
        if crlf: a=a.replace('\n','\r\n'); b=b.replace('\n','\r\n')
        assert s.count(a)==1,(f,a,s.count(a))
        s=s.replace(a,b)
    io.open(R+f,'w',encoding='utf-8',newline='').write(s)
ed('server/Services/SensorService.luau',[
("		SetRuntimeZone(player, id, center, size) · ClearRuntimeZone(player, id)\n","		SetRuntimeZone(player, id, center, size) · ClearRuntimeZone(player, id)\n		SetHidden(player, inst, on) — 그 플레이어에게는 없는 파트(화면에서 옮긴 소품의 원래 자리) · Sees(player, part, judge) — 화면에 보이는지\n"),
("local ownedById = {} -- userId -> { JudgeId -> 후보 }\n","local ownedById = {} -- userId -> { JudgeId -> 후보 }\nlocal hidden = {} -- userId -> { 파트 -> true }\n"),
("local function ownerOf(part)\n","function SensorService.SetHidden(player, inst, on)\n	local mine = hidden[player.UserId] or {}\n	hidden[player.UserId] = mine\n	mine[inst] = on or nil\nend\n\nlocal function isHidden(inst, userId)\n	local mine = userId and hidden[userId]\n	return mine ~= nil and mine[inst] == true\nend\n\nlocal function ownerOf(part)\n"),
("		return false -- 남의 연출 대상은 없는 것으로 본다\n	end\n","		return false -- 남의 연출 대상은 없는 것으로 본다\n	end\n	if isHidden(part, userId) then\n		return false\n	end\n"),
("		if c.kind == \"Point\" or (c.userId and c.userId ~= userId) then\n","		if c.kind == \"Point\" or (c.userId and c.userId ~= userId) or isHidden(c.inst, userId) then\n"),
("-- 마지막 카메라 패킷에서 지난 실제 초","""-- 소품이 지금 화면에 보이는지(UnseenDespawn.Seen: 화면 안이고 가운데·위·아래 중 한 점이 안 가려짐). 카메라를 모르면 보인다고 본다.
-- 화면 비율은 서버가 모르므로 넓은 화면으로 잡는다(보이는 데서 바뀌지 않는 쪽).
function SensorService.Sees(player, part, judge)
	local st = states[player]
	local character = player.Character
	if not (st and st.cam and character) or os.clock() - st.cam.t > CAMERA_STALE_SECONDS then
		return true
	end
	local cf, h = st.cam.cf, part.ExtentsSize / 2
	local v = math.tan(math.rad(st.cam.fov) / 2)
	local u = v * SEES_ASPECT
	local right, left, top, bottom, front = 0, 0, 0, 0, 0
	for i = 0, 7 do
		local corner = part.CFrame * Vector3.new(i % 2 == 0 and h.X or -h.X, i % 4 < 2 and h.Y or -h.Y, i < 4 and h.Z or -h.Z)
		local p = cf:PointToObjectSpace(corner)
		if p.X > -p.Z * u then right += 1 end
		if p.X < p.Z * u then left += 1 end
		if p.Y > -p.Z * v then top += 1 end
		if p.Y < p.Z * v then bottom += 1 end
		if p.Z > 0 then front += 1 end
	end
	if right == 8 or left == 8 or top == 8 or bottom == 8 or front == 8 then
		return false
	end
	for _, dy in { 0, 0.8, -0.8 } do
		local at = judge.Position + Vector3.yAxis * (judge.Size.Y / 2 * dy)
		local hit = firstSolid(character, cf.Position, at - cf.Position, player.UserId)
		if hit == nil or hit.Instance == part or hit.Instance == judge then
			return true
		end
	end
	return false
end

-- 마지막 카메라 패킷에서 지난 실제 초"""),
("local MAX_RAY_SKIPS = 16\n","local MAX_RAY_SKIPS = 16\nlocal SEES_ASPECT = 2.4 -- Sees가 잡는 화면 가로세로비\n"),
])
s=io.open(R+'server/Services/SensorService.luau',encoding='utf-8').read()
i=s.index('PlayerRemoving'); print(s[i-100:i+300])
ed('server/Services/InspectionSensor.luau',[("SensorService.PointOf(targetId)","SensorService.PointOf(targetId, player)")])
ed('server/Main.server.luau',[('"InspectionSensor", ','"InspectionSensor", "InspectionAnomalyService", ')])
ed('client/ClientMain.client.luau',[('"RoomDarkness", ','"RoomDarkness", "MovedProps", ')])
ed('tests/RunAllTests.luau',[('"ResultTests" }','"ResultTests", "AnomalyTests" }')])
ed('server/Services/NightService.luau',[("	- 지금 일차는 플레이어 속성","	- \"props\": 점검 이상으로 내 화면에서만 옮겨 놓은 소품 목록. 보내는 곳은 InspectionAnomalyService.\n	- 지금 일차는 플레이어 속성")])
