-- Ce qui donne du punch : impacts, poussière, confettis, secousses, zone d'arrivée, bateaux qui flottent.
local TweenService = game:GetService("TweenService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Style = require(script.Parent:WaitForChild("Style"))
local creer = Style.creer
local Effets = { secousse = 0 }
local L, P, C = Config.DemiLargeur, Config.DemiLongueur, Config.ProfondeurCamp
local FUMEE, ETINCELLE = "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/sparkles_main.dds"
local BLANC = Color3.new(1, 1, 1)

local function animer(o, duree, props, style)
	TweenService:Create(o, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end
local function invisible(nom, cf)
	return creer("Part", { Name = nom, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Transparency = 1, Size = Vector3.new(1, 1, 1), CFrame = cf }, workspace)
end

-- Quelqu'un vient d'être touché : onde au sol, éclats, nuage
function Effets.impact(pos, force)
	local p = invisible("Impact", CFrame.new(pos))
	local eclats = creer("ParticleEmitter", { Enabled = false, Texture = ETINCELLE, Lifetime = NumberRange.new(0.35, 0.7), Speed = NumberRange.new(16, 30), SpreadAngle = Vector2.new(180, 180), Drag = 4, Rate = 0, LightEmission = 1, Size = NumberSequence.new(1.5, 0), Color = ColorSequence.new(Color3.fromRGB(255, 236, 150), Color3.fromRGB(255, 120, 40)) }, p)
	local nuage = creer("ParticleEmitter", { Enabled = false, Texture = FUMEE, Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(6, 12), SpreadAngle = Vector2.new(180, 180), Drag = 3, Rate = 0, LightInfluence = 1, Size = NumberSequence.new(1.6, 4), Transparency = NumberSequence.new(0.45, 1), Color = ColorSequence.new(BLANC) }, p)
	eclats:Emit(26)
	nuage:Emit(10)
	local onde = creer("Part", { Name = "Onde", Shape = Enum.PartType.Cylinder, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 190, 90), Transparency = 0.35, Size = Vector3.new(0.12, 2, 2), CFrame = CFrame.new(pos.X, 0.3, pos.Z) * CFrame.Angles(0, 0, math.pi / 2) }, workspace)
	animer(onde, 0.45, { Size = Vector3.new(0.12, 20, 20), Transparency = 1 })
	Effets.secousse = math.max(Effets.secousse, force)
	task.delay(1, function()
		p:Destroy()
		onde:Destroy()
	end)
end

-- Poussière sous les pieds de tous ceux qui courent vite
local suivis, dernierTour = {}, 0
function Effets.poussiere(t)
	if t - dernierTour < 0.2 then
		return
	end
	local dt = t - dernierTour
	dernierTour = t
	local vus = {}
	for _, m in workspace:GetChildren() do
		local r = m:FindFirstChildOfClass("Humanoid") and m:FindFirstChild("HumanoidRootPart")
		if r then
			local e = suivis[r]
			if not e then
				local a = creer("Attachment", { Name = "Pieds", CFrame = CFrame.new(0, -2.7, 0.6) }, r)
				e = { emetteur = creer("ParticleEmitter", { Enabled = false, Texture = FUMEE, Rate = 14, Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(35, 35), Size = NumberSequence.new(0.7, 2.2), Transparency = NumberSequence.new(0.6, 1), Color = ColorSequence.new(BLANC), LightInfluence = 1 }, a), pos = r.Position }
			end
			local d = (r.Position - e.pos) * Vector3.new(1, 0, 1)
			e.emetteur.Enabled = d.Magnitude / dt > 17
			e.pos = r.Position
			vus[r] = e
		end
	end
	suivis = vus
end

-- La zone à atteindre s'illumine devant ceux qui courent
local zone = creer("Part", { Name = "Arrivee", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Material = Enum.Material.Neon, Color = Color3.fromRGB(80, 255, 130), Transparency = 1, Size = Vector3.new(2 * L - 2, 0.05, C - 3) }, workspace)
function Effets.arrivee(visible, sens, t)
	zone.Transparency = if visible then 0.68 + 0.14 * math.sin(t * 5) else 1
	zone.CFrame = CFrame.new(0, 0.18, (P + C / 2) * sens)
end

-- Bateaux et bouées : léger roulis
local flotte, lieuVu = {}, nil
function Effets.flotter(lieu, t)
	if lieu ~= lieuVu then
		local piste = workspace:FindFirstChild("Piste")
		local decor = piste and lieu and piste:FindFirstChild(lieu)
		if not decor then
			return
		end
		lieuVu, flotte = lieu, {}
		for _, m in decor:GetChildren() do
			if m.Name == "Flotte" then
				table.insert(flotte, { m, m:GetPivot() })
			end
		end
	end
	for i, f in flotte do
		if f[1].Parent then
			f[1]:PivotTo(f[2] * CFrame.new(0, math.sin(t * 1.1 + i) * 0.7, 0) * CFrame.Angles(math.sin(t * 0.8 + i) * 0.05, 0, math.sin(t * 0.9 + i * 2) * 0.07))
		end
	end
end

local PAPIERS = { Color3.fromRGB(255, 90, 110), Color3.fromRGB(255, 214, 70), Color3.fromRGB(90, 200, 255), Color3.fromRGB(130, 235, 120), Color3.fromRGB(190, 120, 255) }
function Effets.confettis(gui)
	local nappe = creer("Frame", { Name = "Confettis", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 8 }, gui)
	for i = 1, 54 do
		local x, duree = math.random(), 1.8 + math.random() * 1.8
		local f = creer("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, -0.05 - math.random() * 0.25), Size = UDim2.fromOffset(math.random(7, 12), math.random(12, 20)), Rotation = math.random(0, 360), BackgroundColor3 = PAPIERS[i % #PAPIERS + 1], BorderSizePixel = 0, ZIndex = 8 }, nappe)
		animer(f, duree, { Position = UDim2.fromScale(x + (math.random() - 0.5) * 0.25, 1.1), Rotation = math.random(-700, 700) }, Enum.EasingStyle.Linear)
	end
	task.delay(4, function()
		nappe:Destroy()
	end)
end

-- Secousse douce de la caméra, vite amortie
function Effets.secouer(h, dt)
	if Effets.secousse > 0.01 then
		Effets.secousse *= math.max(0, 1 - dt * 7)
		h.CameraOffset = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * Effets.secousse
	elseif Effets.secousse > 0 then
		Effets.secousse, h.CameraOffset = 0, Vector3.zero
	end
end
return Effets
