-- Le ballon à l'écran : chaque téléphone le calcule lui-même entre deux frappes, donc jamais de saccade.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Balle = require(Shared:WaitForChild("Balle"))
local Style = require(script.Parent:WaitForChild("Style"))
local V = Vector3.new
local creer = Style.creer
local Ballon = { p = V(0, Balle.R, 0), porteur = 0, vitesse = 0, contact = nil, libre = false }
local b = { p = V(0, Balle.R, 0), v = Vector3.zero, s = 0 }
local ecart, rot, pose = Vector3.zero, CFrame.new(), true
local mains, haut = false, false

-- Sphère blanche et douze pastilles noires, comme un vrai ballon
local modele = creer("Model", { Name = "Ballon" }, nil)
local function morceau(props)
	local p = { Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, Material = Enum.Material.SmoothPlastic, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }
	for cle, v in props do
		p[cle] = v
	end
	return creer("Part", p, modele)
end
local R = Balle.R
local coeur = morceau({ Name = "Coeur", Shape = Enum.PartType.Ball, Size = V(2 * R, 2 * R, 2 * R), Color = Color3.fromRGB(250, 250, 252), Reflectance = 0.03 })
local taches = {}
do
	local o = (1 + math.sqrt(5)) / 2
	for a = -1, 1, 2 do
		for c = -1, 1, 2 do
			for _, d in { V(0, a, c * o), V(a, c * o, 0), V(c * o, 0, a) } do
				local u = d.Unit
				local p = morceau({ Name = "Tache", Shape = Enum.PartType.Cylinder, Size = V(0.1, R * 0.72, R * 0.72), Color = Color3.fromRGB(20, 22, 30), CastShadow = false })
				table.insert(taches, { p, CFrame.lookAt(u * R * 0.915, u * 2 * R) * CFrame.Angles(0, math.pi / 2, 0) })
			end
		end
	end
end
local ombre = morceau({ Name = "Ombre", Shape = Enum.PartType.Cylinder, Size = V(0.03, 2, 2), Color = Color3.fromRGB(8, 18, 8), CastShadow = false, Transparency = 0.5 })
local a1, a2 = creer("Attachment", { Position = V(0, R * 0.75, 0) }, coeur), creer("Attachment", { Position = V(0, -R * 0.75, 0) }, coeur)
local sillage = creer("Trail", { Attachment0 = a1, Attachment1 = a2, Lifetime = 0.34, LightEmission = 0.8, FaceCamera = true, Enabled = false, Transparency = NumberSequence.new(0.35, 1), WidthScale = NumberSequence.new(1, 0.1) }, coeur)
local etincelles = creer("ParticleEmitter", { Enabled = false, Rate = 60, Lifetime = NumberRange.new(0.25, 0.5), Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(1.1, 0), LightEmission = 1, Transparency = NumberSequence.new(0.1, 1) }, coeur)
modele.Parent = workspace
Ballon.modele = modele
local effet = nil

local function voir(e, etat)
	if Ballon.contact then
		Ballon.contact(e, etat)
	end
end
-- Message du serveur ; `corps(id)` rend le personnage numéro id
function Ballon.recevoir(m)
	local avant = Ballon.p
	Ballon.porteur, mains, haut, pose = m.o, m.m == true, m.h == true, m.g == "Pose"
	b.p, b.v, b.s, b.reste = m.p, m.v, m.s, 0
	if m.o == 0 then
		Balle.avancer(b, math.clamp(workspace:GetServerTimeNow() - m.t, 0, 0.35))
	end
	if m.g then -- une vraie frappe, pas un simple rappel
		effet = Config.article("Effet", m.e or "Blanc")
		Ballon.feu, sillage.Lifetime, etincelles.Rate = nil, 0.34, 60
		sillage.Color = ColorSequence.new(effet.c[1], effet.c[2])
		etincelles.Color = ColorSequence.new(effet.c[1], effet.c[2])
	end
	local cible = if m.o == 0 or pose then b.p else avant
	ecart = avant - cible
	if ecart.Magnitude > 30 or pose then
		ecart = Vector3.zero
	end
	Ballon.libre = m.o == 0
end
-- Boule de feu : après un tir surpuissant
function Ballon.embraser()
	Ballon.feu = os.clock() + 1.4
	local c = if effet and effet.id ~= "Blanc" then effet.c else { Color3.fromRGB(255, 226, 120), Color3.fromRGB(255, 84, 24) }
	sillage.Color, etincelles.Color = ColorSequence.new(c[1], c[2]), ColorSequence.new(c[1], c[2])
	sillage.Lifetime, etincelles.Rate = 0.75, 170
end
function Ballon.placer(p) -- pour le ralenti
	coeur.CFrame = CFrame.new(p) * rot
	for _, x in taches do
		x[1].CFrame = coeur.CFrame * x[2]
	end
	ombre.CFrame = CFrame.new(p.X, 0.05, p.Z) * CFrame.Angles(0, 0, math.pi / 2)
end
local dernier = b.p
function Ballon.image(dt, corps)
	local cible
	local m = Ballon.porteur ~= 0 and corps(Ballon.porteur)
	local r = m and m:FindFirstChild("HumanoidRootPart")
	if r and not (pose and not haut) then
		cible = if mains then Balle.mains(r.CFrame, haut) else Balle.pied(r.CFrame, (r.AssemblyLinearVelocity * V(1, 0, 1)).Magnitude, os.clock())
		if Ballon.suivi ~= Ballon.porteur then -- la balle rejoint le pied en douceur
			ecart = Ballon.p - cible
			ecart = if ecart.Magnitude > 14 then ecart.Unit * 14 else ecart
		end
	else
		if Ballon.libre then
			Balle.avancer(b, dt, voir)
		end
		cible = b.p
	end
	Ballon.suivi = Ballon.porteur
	ecart *= math.exp(-dt * 13)
	local p = cible + ecart
	local s = Ballon.saut -- sombrero, arc-en-ciel : la balle passe au-dessus
	if s then
		local u = (os.clock() - s.t) / s.d
		if u >= 1 or Ballon.porteur ~= s.n then
			Ballon.saut = nil
		else
			p += V(0, math.sin(u * math.pi) * s.h, 0)
		end
	end
	Ballon.p, Ballon.v = p, (p - dernier) / math.max(dt, 0.001)
	local d = p - dernier
	dernier = p
	Ballon.vitesse = d.Magnitude / math.max(dt, 0.001)
	local axe = V(d.Z, 0, -d.X)
	if axe.Magnitude > 0.001 and not mains then
		rot = CFrame.fromAxisAngle(axe.Unit, math.min(1.2, axe.Magnitude / R)) * rot
	end
	Ballon.placer(p)
	local fond = math.clamp(p.Y / 30, 0, 1)
	ombre.Transparency = 0.45 + fond * 0.35
	ombre.Size = V(0.03, 1.9 + fond * 1.6, 1.9 + fond * 1.6)
	local rapide = Ballon.libre and Ballon.vitesse > 48
	sillage.Enabled = rapide
	local feu = Ballon.feu ~= nil and os.clock() < Ballon.feu
	etincelles.Enabled = (rapide and effet ~= nil and effet.id ~= "Blanc") or feu or Ballon.aura == true
end
return Ballon
