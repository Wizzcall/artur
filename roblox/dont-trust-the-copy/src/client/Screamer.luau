-- Screamer plein écran, réservé à la poupée maudite (attrapé ou tué : voir Terror).
-- Noir et silence, puis le visage, d'un coup.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Creature = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Creature"))
local Music = require(script.Parent:WaitForChild("Music"))
local Mutation = require(script.Parent:WaitForChild("Mutation"))

local Screamer = {}

local HUSH, END = 0.45, 1.75
local LOOKS = { death = "burnt", doll = "doll" }

local busy = false

function Screamer.busy()
	return busy
end

-- kind : "death" ou "doll" ; look et cry : ceux du coupable, s'il en a choisi
function Screamer.play(gui, kind, look, cry)
	if busy then
		return
	end
	busy = true
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.new(0, 0, 0)
	back.BorderSizePixel = 0
	back.ZIndex = 60
	back.Parent = gui
	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(70, 66, 74)
	view.LightColor = Color3.fromRGB(255, 236, 220)
	view.LightDirection = Vector3.new(0.35, 0.7, 1) -- éclairé par en dessous
	view.ZIndex = 61
	view.Visible = false
	view.Parent = back
	local rig = Creature.build(look or LOOKS[kind] or "stalker")
	rig.model.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 58
	camera.Parent = view
	view.CurrentCamera = camera

	local random = Random.new()
	local start = os.clock()
	local shoutOff
	Music.duck(true)
	local connection
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		if t >= END then
			connection:Disconnect()
			if shoutOff then
				shoutOff(0.15)
			end
			Music.duck(false)
			back:Destroy()
			busy = false
			return
		end
		if t < HUSH then
			return
		end
		if not shoutOff then
			shoutOff = Mutation.cry(1, cry)
		end
		-- Le visage attend que le cri sorte vraiment : image et son au même instant
		if not view.Visible then
			if not Mutation.heard() then
				return
			end
			view.Visible = true
			start = os.clock() - HUSH
			t = HUSH
		end
		local push = math.clamp((t - HUSH) / 0.14, 0, 1)
		local slow = (t - HUSH) / (END - HUSH)
		local face = Creature.pose(rig, CFrame.new(), 0, 0, 1, random:NextNumber(-0.09, 0.09), 0.2 + 0.9 * Mutation.mouth())
		local distance = 6 - 3.1 * push - 0.5 * slow
		camera.CFrame = CFrame.lookAt(face + Vector3.new(0, -0.35, -distance), face - Vector3.new(0, 0.4, 0))
			* CFrame.new(random:NextNumber(-0.08, 0.08), random:NextNumber(-0.08, 0.08), 0)
			* CFrame.Angles(0, 0, random:NextNumber(-0.06, 0.06))
	end)
end

return Screamer
