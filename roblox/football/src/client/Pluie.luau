-- La pluie : gouttes autour de la caméra, éclaboussures au sol, bruit de fond. Tout se passe sur le téléphone.
local Images = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Images"))
local V = Vector3.new
local Pluie = { active = false }
local nuage, sol, gouttes, eclats, son = nil, nil, nil, nil, nil
local function emetteur(parent, props)
	local e = Instance.new("ParticleEmitter")
	for cle, v in props do
		e[cle] = v
	end
	e.Parent = parent
	return e
end
local function plaque(nom)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = nom, V(70, 0.2, 70), 1, true, false, false, false, false
	return p
end
local function creer()
	nuage, sol = plaque("Nuage"), plaque("Flaque")
	gouttes = emetteur(nuage, {
		Texture = "rbxassetid://" .. Images.Goutte, Rate = 520, Lifetime = NumberRange.new(0.42, 0.55), Speed = NumberRange.new(78, 92), EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(3, 3), Size = NumberSequence.new(2.6), Transparency = NumberSequence.new(0.45), Color = ColorSequence.new(Color3.fromRGB(205, 218, 235)), LightEmission = 0.15,
		LightInfluence = 0.7, Orientation = Enum.ParticleOrientation.VelocityParallel,
	})
	eclats = emetteur(sol, {
		Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 170, Lifetime = NumberRange.new(0.12, 0.2), Speed = NumberRange.new(2, 5), EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(40, 40), Size = NumberSequence.new(0.12, 0.34), Transparency = NumberSequence.new(0.5, 1), Color = ColorSequence.new(Color3.fromRGB(215, 226, 240)), LightInfluence = 0.7,
	})
	son = Instance.new("Sound")
	son.Name, son.SoundId, son.Looped, son.Volume, son.Parent = "Pluie", "rbxassetid://" .. Images.Pluie, true, 0, workspace
end
-- À chaque image. `oeil` : la caméra ; `fort` : volume voulu
function Pluie.image(oui, oeil, dt, fort)
	if not nuage then
		if not oui then
			return
		end
		creer()
	end
	if oui then
		local devant = oeil.LookVector * V(1, 0, 1)
		local c = oeil.Position + (if devant.Magnitude > 0.05 then devant.Unit * 26 else V(0, 0, 0))
		nuage.CFrame, sol.CFrame = CFrame.new(c.X, math.max(oeil.Position.Y + 16, 26), c.Z), CFrame.new(c.X, 0.1, c.Z)
	end
	if oui ~= Pluie.active then
		Pluie.active = oui
		nuage.Parent, sol.Parent = if oui then workspace else nil, if oui then workspace else nil
		if oui then
			gouttes:Emit(120)
			son:Play()
		end
	end
	son.Volume += ((if oui then fort or 0.3 else 0) - son.Volume) * math.min(1, dt * 3)
	if not oui and son.Playing and son.Volume < 0.01 then
		son:Stop()
	end
end
return Pluie
