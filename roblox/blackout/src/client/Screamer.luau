-- Le screamer : silence, noir total, puis son visage surgit et la mâchoire se décroche.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Monstre = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Monstre"))
local Sons = require(script.Parent:WaitForChild("Sons"))

local Screamer = {}
Screamer.actif = false

local SCENE = CFrame.new(0, 3000, 0) -- loin de tout : seul son visage est éclairé
local modele, corps, basse, face

local function preparer()
	modele, corps = Monstre.construire()
	corps.Anchored = true
	corps.CFrame = SCENE + Vector3.new(0, 0, 400)
	basse = Instance.new("PointLight") -- éclairage par-dessous, comme une lampe tombée au sol
	basse.Color = Color3.fromRGB(255, 226, 190)
	basse.Range = 11
	local support = Instance.new("Part")
	support.Anchored, support.CanCollide, support.Transparency = true, false, 1
	support.Size = Vector3.new(0.2, 0.2, 0.2)
	support.CFrame = SCENE * CFrame.new(0.5, -1.6, -1)
	support.Parent = modele
	basse.Parent = support
	face = basse:Clone()
	face.Color = Color3.fromRGB(255, 60, 40)
	local support2 = support:Clone()
	support2:ClearAllChildren()
	support2.CFrame = SCENE * CFrame.new(-1.8, 1.2, 0.4)
	support2.Parent = modele
	face.Parent = support2
	modele.Parent = workspace
end

-- Pose du visage. p : 0 loin -> 1 collé à la caméra ; ouverture : 0 -> 1
function Screamer.poser(camera, p, ouverture, t, secousse, renverse)
	local tete = modele:FindFirstChild("Tete")
	local machoire, bouche = modele:FindFirstChild("Machoire"), modele:FindFirstChild("Bouche")
	local distance = 7 - 4.75 * p
	-- La tête est à (0 ; 4,1 ; -1,2) du corps ; le corps fait face à la caméra (+Z)
	corps.CFrame = SCENE * CFrame.new(0, -4.0 - 0.1 * p, -distance - 1.2) * CFrame.Angles(0, math.pi, 0)
	local penche = 0.19 + math.sin(t * 47) * 0.13 * secousse - 0.25 * p
	tete.Joint.C0 = CFrame.new(0, 4.1, -1.2) * CFrame.Angles(math.sin(t * 61) * 0.05 * secousse, math.sin(t * 53) * 0.09 * secousse, penche)
	machoire.Joint.C0 = CFrame.new(0, -1.08 - 0.62 * ouverture, -0.42 - 0.07 * ouverture) * CFrame.Angles(-0.22 * ouverture, 0, 0.12 * ouverture)
	bouche.Size = Vector3.new(0.62 + 0.14 * ouverture, 0.62 + 1.05 * ouverture, 0.3)
	bouche.Joint.C0 = CFrame.new(0, -0.72 - 0.27 * ouverture, -0.62)
	for nom, x in { G = -1, D = 1 } do -- les mains entrent dans le cadre
		local bras, avant = modele:FindFirstChild("Bras" .. nom), modele:FindFirstChild("AvantBras" .. nom)
		-- Coudes écartés, doigts qui se referment de chaque côté du visage
		bras.Joint.C0 = CFrame.new(1.2 * x, 2.6, -0.2) * CFrame.Angles(1.15, 0, 0.75 * x) * CFrame.new(0, -1.5, 0)
		avant.Joint.C0 = CFrame.new(0, -1.45, 0) * CFrame.Angles(1.35 - 0.2 * p, 0, -0.75 * x) * CFrame.new(0, -1.55, 0)
	end
	local function bruit()
		return (math.random() - 0.5) * secousse
	end
	camera.CFrame = SCENE * CFrame.new(bruit() * 0.09, bruit() * 0.09 - 0.62 * p, 0) * CFrame.Angles(bruit() * 0.05, bruit() * 0.05, bruit() * 0.12 + (if renverse then math.pi * math.min(1, 0.72 + p * 0.28) else 0))
	camera.FieldOfView = 62 + 16 * p
	camera.Focus = SCENE
end

function Screamer.jouer(noir)
	if not modele then
		preparer()
	end
	Screamer.actif = true
	local camera = workspace.CurrentCamera
	Sons.silence()
	local ambiante, fin, champ = Lighting.Ambient, Lighting.FogEnd, camera.FieldOfView

	-- 1. Noir et silence : le cerveau attend. Durée variable, donc impossible à anticiper.
	noir.BackgroundTransparency = 0
	Sons.jouer("Os", 0.9)
	task.wait(0.55 + math.random() * 0.5)
	Sons.obtenir("Os"):Stop()
	task.wait(0.22)

	-- 2. Elle surgit
	camera.CameraType = Enum.CameraType.Scriptable
	Lighting.Ambient = Color3.new(0, 0, 0)
	Sons.jouer("Cri", 4, 0.94)
	Sons.jouer("CriMonstre", 3.4, 0.8)
	Sons.jouer("CriFond", 2.6)
	noir.BackgroundTransparency = 1
	local debut = os.clock()
	local DUREE = 2.1
	local renverse = math.random() < 0.33
	while true do
		local t = os.clock() - debut
		if t >= DUREE then
			break
		end
		-- Bond en 0,16 s, puis elle continue d'approcher en hurlant
		local p = if t < 0.16 then (t / 0.16) * 0.8 else 0.8 + 0.2 * math.min(1, (t - 0.16) / 1.6)
		local ouverture = math.clamp((t - 0.08) / 0.3, 0, 1)
		Screamer.poser(camera, p, ouverture, t, 1, renverse)
		basse.Brightness = 3.2 + math.sin(t * 31) * 0.5
		face.Brightness = 1.6
		-- Deux coupures brèves seulement (pas de stroboscope, pour les joueurs photosensibles)
		local coupure = (t > 0.62 and t < 0.72) or (t > 1.3 and t < 1.42)
		noir.BackgroundTransparency = if coupure then 0 else 1
		RunService.RenderStepped:Wait()
	end

	-- 3. Coupure nette
	noir.BackgroundTransparency = 0
	Sons.silence()
	Lighting.Ambient, Lighting.FogEnd = ambiante, fin
	camera.FieldOfView = champ
	camera.CameraType = Enum.CameraType.Custom
	corps.CFrame = SCENE + Vector3.new(0, 0, 400)
	task.wait(0.9)
	Screamer.actif = false
end

return Screamer
