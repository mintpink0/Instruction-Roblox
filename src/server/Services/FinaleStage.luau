--[[
	FinaleStage — 5일차 피날레의 무대(서버): 경비실 문 잠금, 창밖 정장 남자. 정본: FinaleDirector.SealDoors/DisarmDoors · FinaleMob.
	순서는 Core/FinaleFlow가 쥔다. DirectionService가 플레이어마다 만들어 flow.Stage에 붙인다. 창밖 남자의 모양은 클라이언트(DirectionController)가 그린다.
	응시 상자는 두지 않는다 — 「봤다」는 화면에 보인 시간으로만 재고 조준점 응시는 세지 않는다.
]]

local CollectionService = game:GetService("CollectionService")

local Shared = game:GetService("ReplicatedStorage").Shared
local FinaleData = require(Shared.FinaleData)
local MapData = require(Shared.MapData)
local StandInShapes = require(Shared.StandInShapes)
local UnityFrame = require(Shared.UnityFrame)
local Vocabulary = require(Shared.Core.Vocabulary)
local DoorService = require(script.Parent.DoorService)

local WINDOW_ID = "finale.window"
local LETMEIN_HEIGHT = 1.5 -- 「들어가게 해줘」 소리가 나는 높이(m, FinaleDirector.Run)
local S = UnityFrame.ToStuds
local Src = Vocabulary.ActionSource

local FinaleStage = {}

local function anchor()
	for _, a in MapData.StageAnchors do
		if a.Id == FinaleData.WindowAnchor then return a end
	end
	error("창밖 자리가 없음: " .. FinaleData.WindowAnchor)
end

-- send(cmd, data) = Remotes.Direction. clearStage() = 서 있는 연출을 모두 거둔다. box = 경비실 상자, doorCenter(model) = 닫힌 문 가운데.
function FinaleStage.new(player, send, clearStage, box, doorCenter)
	local doors = {} -- { door, wasLocked, wasOpen }
	local stage = { Clear = clearStage }

	function stage.Seal()
		if #doors > 0 then return end -- 처음부터 다시 할 때는 이미 잠겨 있다
		local half = box.Size / 2 + FinaleData.DoorBoxExpandMeters / 2 / UnityFrame.MetersPerStud
		for _, door in CollectionService:GetTagged("Openable") do
			if door:GetAttribute("Kind") ~= "Openable" then continue end -- 막힌 문은 원래 잠겨 있고, 서랍은 문이 아니다
			local at = doorCenter(door)
			if not at or math.abs(at.X - box.Center.X) > half.X or math.abs(at.Z - box.Center.Z) > half.Z then continue end
			table.insert(doors, { door = door, wasLocked = door:GetAttribute("Locked") == true, wasOpen = DoorService.IsOpen(door) })
			DoorService.Close(door, player, Src.Direction)
			DoorService.SetLocked(door, true)
		end
		print(("[Finale] 경비실 문 %d개 잠금 — 경비실을 나갈 수 없다"):format(#doors))
	end

	-- 결말부터는 잠긴 문의 안내와 [E]도 막는다(FinaleDirector.Update).
	function stage.BlockDoors(on)
		for _, d in doors do d.door:SetAttribute("Enabled", if on then false else nil) end
	end

	function stage.Unseal()
		stage.BlockDoors(false)
		for _, d in doors do
			if not d.wasLocked then DoorService.SetLocked(d.door, false) end
			if d.wasOpen then DoorService.Open(d.door, player, Src.Direction) end
		end
		table.clear(doors)
	end

	function stage.ShowWindow()
		local a = anchor()
		send("spawn", { id = WINDOW_ID, standIn = FinaleData.WindowStandIn, cframe = CFrame.lookAlong(a.Position, a.Look) })
		send("sound", { name = FinaleData.LetMeInSound, position = a.Position + Vector3.yAxis * S(LETMEIN_HEIGHT) })
	end

	function stage.HideWindow()
		send("clear", { id = WINDOW_ID })
	end

	function stage.Knock()
		send("sound", { name = FinaleData.KnockSound, position = anchor().Position + Vector3.yAxis * S(StandInShapes.Of(FinaleData.WindowStandIn).AimY) })
	end

	-- 플레이어 귀 자리에서 난다
	function stage.WipeSound()
		local head = player.Character and player.Character:FindFirstChild("Head")
		if head then send("sound", { name = FinaleData.WipeSound, position = head.Position }) end
	end

	return stage
end

return FinaleStage
