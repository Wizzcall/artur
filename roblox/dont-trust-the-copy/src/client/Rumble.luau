-- La manette vibre : sourdement quand il approche, d'un coup quand il crie.
local HapticService = game:GetService("HapticService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Sfx = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Sfx"))

local Rumble = {}

local LARGE, SMALL = Enum.VibrationMotor.Large, Enum.VibrationMotor.Small
local PADS = { [Enum.UserInputType.Gamepad1] = true, [Enum.UserInputType.Gamepad2] = true, [Enum.UserInputType.Gamepad3] = true, [Enum.UserInputType.Gamepad4] = true }
local danger, kick, kickUntil, sent = 0, 0, 0, 0

local function motors(large, small)
	for pad in PADS do
		if UserInputService:GetGamepadConnected(pad) then
			pcall(function()
				HapticService:SetMotor(pad, LARGE, large)
				HapticService:SetMotor(pad, SMALL, small)
			end)
		end
	end
end

-- 0 à 1 : à quel point il est près
function Rumble.danger(value)
	danger = value
end

function Rumble.pulse(strength, seconds)
	kick, kickUntil = strength, os.clock() + seconds
end

function Rumble.start()
	Sfx.onRoar = function(power)
		Rumble.pulse(math.clamp(power, 0.4, 1), 1.1)
	end
	local clock = 0
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		if clock < 0.08 then
			return
		end
		clock = 0
		local now, large = os.clock(), 0
		-- Celui qui joue au clavier n'a pas une manette qui saute sur son bureau
		if PADS[UserInputService:GetLastInputType()] then
			if now < kickUntil then
				large = kick
			elseif danger > 0.25 then
				-- Une respiration lourde, plus serrée quand il est tout près
				local breath = math.max(0, math.sin(now * (2.2 + danger * 3)))
				large = (danger - 0.25) * 0.6 * breath
			end
		end
		if large > 0 or sent > 0 then
			motors(large, if now < kickUntil then large * 0.8 else 0)
			sent = large
		end
	end)
end

return Rumble
