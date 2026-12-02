-- 판정 입력 신호 한 건(유니티 JudgeSignal). 값 테이블이고 만든 뒤 바꾸지 않는다.
-- 다인 서버: Player 필드로 신호가 어느 플레이어의 것인지 싣는다(ForPlayer). 유니티엔 없는 필드다.
local Vocabulary = require(script.Parent.Vocabulary)

local K = Vocabulary.SignalKind
local Space = Vocabulary.SpaceId
local Src = Vocabulary.ActionSource
local ZERO = Vector3.zero

local JudgeSignal = {}

function JudgeSignal.new(kind, space, targetId, source, flag, value, point)
	return table.freeze({
		Kind = kind,
		Space = space,
		TargetId = targetId or "",
		Source = source,
		Flag = flag,
		Value = value,
		Point = point or ZERO,
	})
end

function JudgeSignal.ForPlayer(signal, player)
	local c = table.clone(signal)
	c.Player = player
	return table.freeze(c)
end

function JudgeSignal.Tick(seconds) return JudgeSignal.new(K.Tick, Space.None, "", Src.Direction, false, seconds) end
function JudgeSignal.DoorCommand(doorId, isClose, source) return JudgeSignal.new(K.DoorCommandAccepted, Space.None, doorId, source, isClose, 0) end
function JudgeSignal.Target(kind, targetId) return JudgeSignal.new(kind, Space.None, targetId, Src.Player, false, 0) end
function JudgeSignal.OfSpace(kind, space) return JudgeSignal.new(kind, space, "", Src.Player, false, 0) end
function JudgeSignal.Gaze(firstVisibleTargetId, sampleSeconds) return JudgeSignal.new(K.GazeSample, Space.None, firstVisibleTargetId, Src.Player, false, sampleSeconds) end
function JudgeSignal.Flashlight(isOn) return JudgeSignal.new(K.FlashlightChanged, Space.None, "", Src.Player, isOn, 0) end
function JudgeSignal.Tab(isOpen) return JudgeSignal.new(K.TabChanged, Space.None, "", Src.Player, isOpen, 0) end
function JudgeSignal.Cue(cueId, sourcePoint) return JudgeSignal.new(K.CueStarted, Space.None, cueId, Src.Direction, false, 0, sourcePoint) end
function JudgeSignal.CueEnd(cueId) return JudgeSignal.new(K.SequenceEnded, Space.None, cueId, Src.Direction, false, 0) end
function JudgeSignal.Pose(feet, yawDegrees) return JudgeSignal.new(K.PlayerPose, Space.None, "", Src.Player, false, yawDegrees, feet) end
function JudgeSignal.Run(running) return JudgeSignal.new(K.Running, Space.None, "", Src.Player, running, 0) end
function JudgeSignal.Beam(litTargetId, sampleSeconds) return JudgeSignal.new(K.BeamSample, Space.None, litTargetId, Src.Player, false, sampleSeconds) end
function JudgeSignal.Channel(channelId) return JudgeSignal.new(K.CctvChannel, Space.None, channelId, Src.Player, false, 0) end
function JudgeSignal.CctvView(channelId, sampleSeconds) return JudgeSignal.new(K.CctvViewSample, Space.None, channelId, Src.Player, false, sampleSeconds) end
function JudgeSignal.CctvLeft() return JudgeSignal.new(K.CctvLeft, Space.None, "", Src.Player, false, 0) end
function JudgeSignal.Pitch(pitchDegrees) return JudgeSignal.new(K.LookPitch, Space.None, "", Src.Player, false, pitchDegrees) end
function JudgeSignal.PhoneAnswer() return JudgeSignal.new(K.PhoneAnswered, Space.SecurityRoom, "", Src.Player, false, 0) end

return table.freeze(JudgeSignal)
