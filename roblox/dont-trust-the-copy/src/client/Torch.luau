-- La lampe de poche du joueur : elle suit la caméra, et faiblit quand la pile se vide.
-- Le serveur décide si elle est allumée ; les autres voient la lumière qu'il pose sur l'avatar.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Torch = {}
local state = nil -- { on, charge, max, drains } au moment `at`
local at = 0
local random = Random.new()

local holder = Instance.new("Part")
holder.Name = "MyTorch"
holder.Size = Vector3.one * 0.1
holder.Transparency = 1
holder.Anchored = true
holder.CanCollide, holder.CanQuery, holder.CanTouch = false, false, false
local light = Instance.new("SpotLight")
light.Face = Enum.NormalId.Front
light.Angle, light.Range = 46, 55
light.Color = Color3.fromRGB(255, 240, 214)
light.Shadows = true
light.Parent = holder
-- Le halo large et faible autour du faisceau, comme une vraie lampe
local spill = Instance.new("SpotLight")
spill.Face = Enum.NormalId.Front
spill.Angle, spill.Range = 120, 26
spill.Color = light.Color
spill.Parent = holder

function Torch.charge() -- entre 0 et 1
	if not state then
		return 1
	end
	local used = if state.on and state.drains then os.clock() - at else 0
	return math.clamp((state.charge - used) / state.max, 0, 1)
end

function Torch.isOn()
	return state ~= nil and state.on
end

function Torch.set(data)
	state, at = data, os.clock()
end

-- 0 à 1 : il approche, et elle le sent avant toi
local fear = 0
function Torch.fear(level)
	fear = level
end

-- Panne passagère, seulement chez toi : la pile ne bouge pas
local failUntil = 0
function Torch.fail(seconds)
	failUntil = os.clock() + seconds
end

local calmUntil, dim = 0, 1
local aim = nil
RunService.RenderStepped:Connect(function(dt)
	local character = Players.LocalPlayer.Character
	local head = character and character:FindFirstChild("Head")
	local camera = workspace.CurrentCamera
	local on = Torch.isOn() and head and camera.CameraType ~= Enum.CameraType.Scriptable
	holder.Parent = if on then camera else nil
	-- Chez toi, celle du serveur ferait double emploi
	local own = character and character:FindFirstChild("Torch")
	local beam = own and own:FindFirstChild("Beam")
	local shared = beam and beam:FindFirstChildOfClass("SpotLight")
	if shared then
		shared.Enabled = false
	end
	if not on then
		aim = nil
		return
	end
	local look = camera.CFrame.LookVector
	local from = head.Position + look * 1.3 + Vector3.new(0, 0.2, 0)
	-- Une main tient cette lampe : le faisceau arrive un peu après ton regard, et tremble quand il est là
	local now = os.clock()
	local tremble = 0.004 + 0.02 * fear
	local target = look + camera.CFrame.RightVector * math.sin(now * 2.3) * tremble + camera.CFrame.UpVector * math.sin(now * 3.1 + 1) * tremble
	aim = if aim then aim:Lerp(target, 1 - math.exp(-dt * 13)) else target
	holder.CFrame = CFrame.lookAt(from, from + aim)
	-- Sous 20 %, elle grésille par à-coups
	local charge = Torch.charge()
	if os.clock() > calmUntil then
		local weak = random:NextNumber() < (if charge < 0.2 then 0.45 elseif fear > 0.35 then 0.4 * fear else 0)
		dim = if weak then random:NextNumber(0.05, 0.6) else 1
		calmUntil = os.clock() + (if weak then random:NextNumber(0.04, 0.12) else random:NextNumber(0.2, 0.9))
	end
	light.Brightness = if os.clock() < failUntil then 0 else 6 * dim * (0.55 + 0.45 * math.min(1, charge * 3))
	spill.Brightness = light.Brightness * 0.1
end)

return Torch
