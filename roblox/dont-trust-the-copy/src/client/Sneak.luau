-- Marcher sans bruit : lent, mais le Traqueur n'entend rien. Ctrl (maintenu), stick gauche, ou le bouton.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Sneak = {}

local SLOW, NORMAL = 8, 16
local on, allowed, button = false, false, nil

local function apply(value)
	value = value and allowed
	if value == on then
		return
	end
	on = value
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = if on then SLOW else NORMAL
		humanoid.CameraOffset = Vector3.new(0, if on then -1.1 else 0, 0)
	end
	button.BackgroundTransparency = if on then 0 else 0.55
end

function Sneak.allow(value)
	allowed = value
	button.Visible = value
	if not value then
		apply(false)
	end
end

function Sneak.start(b)
	button = b
	b.BackgroundTransparency = 0.55
	UserInputService.InputBegan:Connect(function(input)
		if UserInputService:GetFocusedTextBox() then
			return
		elseif input.KeyCode == Enum.KeyCode.LeftControl then
			apply(true)
		elseif input.KeyCode == Enum.KeyCode.ButtonL3 then
			apply(not on)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.LeftControl then
			apply(false)
		end
	end)
end

function Sneak.toggle()
	apply(not on)
end

return Sneak
