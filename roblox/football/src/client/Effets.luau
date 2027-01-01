-- Le réalisme de l'image : ombres des projecteurs, herbe arrachée, éclaboussures, souffle froid, fumigènes, mise au point de cinéma.
-- Tout se passe sur l'appareil du joueur, et s'allège quand il peine.
local Lighting = game:GetService("Lighting")
local Images = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Images"))
local R = require(script.Parent:WaitForChild("Reglages"))
local Tribunes = require(script.Parent:WaitForChild("Tribunes"))
local V, N = Vector3.new, CFrame.new
local cam = workspace.CurrentCamera
local Effets = {}
local dossier = Instance.new("Folder")
dossier.Name, dossier.Parent = "EffetsFoot", workspace
local function id(nom)
	return "rbxassetid://" .. Images.Terrain[nom]
end
-- Une image posée à plat sur l'herbe
local function aPlat(nom, image, taille)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = nom, V(taille, 0.02, taille), 1, true, false, false, false, false
	local d = Instance.new("Decal")
	d.Name, d.Face, d.Texture, d.Parent = "Image", Enum.NormalId.Top, image, p
	return p, d
end
-- Un point invisible d'où partent des particules ; on le déplace, puis on lâche
local function source(nom, props)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = nom, V(0.6, 0.1, 0.6), 1, true, false, false, false, false
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	for c, v in props do
		e[c] = v
	end
	e.Parent, p.Parent = p, dossier
	return function(ou, n)
		p.CFrame = ou
		e:Emit(n)
	end
end
local FUMEE = "rbxasset://textures/particles/smoke_main.dds"
local herbe = source("Herbe", {
	Texture = id("brin"), Lifetime = NumberRange.new(0.5, 0.95), Speed = NumberRange.new(9, 20), SpreadAngle = Vector2.new(32, 32), EmissionDirection = Enum.NormalId.Top, Acceleration = V(0, -46, 0),
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-320, 320), Size = NumberSequence.new(0.34, 0.2), Transparency = NumberSequence.new(0, 0.15), LightInfluence = 1,
	Color = ColorSequence.new(Color3.fromRGB(74, 116, 46), Color3.fromRGB(70, 58, 34)),
})
local eau = source("Eau", {
	Texture = FUMEE, Lifetime = NumberRange.new(0.22, 0.42), Speed = NumberRange.new(6, 13), SpreadAngle = Vector2.new(48, 48), EmissionDirection = Enum.NormalId.Top, Acceleration = V(0, -42, 0),
	Size = NumberSequence.new(0.16, 0.5), Transparency = NumberSequence.new(0.35, 1), Color = ColorSequence.new(Color3.fromRGB(222, 232, 244)), LightInfluence = 0.8,
})
local souffle = source("Souffle", {
	Texture = FUMEE, Lifetime = NumberRange.new(0.7, 1.1), Speed = NumberRange.new(1.4, 2.4), SpreadAngle = Vector2.new(10, 10), EmissionDirection = Enum.NormalId.Front, Drag = 2,
	Size = NumberSequence.new(0.15, 1.1), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(0.25, 0.8), NumberSequenceKeypoint.new(1, 1) }),
	Color = ColorSequence.new(Color3.fromRGB(226, 234, 246)), LightInfluence = 0.7, RotSpeed = NumberRange.new(-30, 30),
})

------------------------------------------------ traces de glissade : elles restent un moment, puis l'herbe se relève
local traces = {}
local function tracer(ou)
	local x = traces[1]
	if #traces < 12 then
		local p, d = aPlat("Trace", id("trace"), 1)
		x = { p = p, d = d }
	else
		table.remove(traces, 1)
	end
	table.insert(traces, x)
	x.fin = os.clock() + 45
	x.p.Size, x.p.CFrame, x.p.Parent = V(2.1, 0.02, 7), ou, dossier
end
-- Un geste vient de partir : ce qu'il fait au terrain
local TERRE = { Glissade = 16, Tacle = 7, Plongeon = 12, Chute = 7, Puissant = 9, Genoux = 14 }
function Effets.geste(m, nom)
	local n = TERRE[nom]
	local r = n and m:FindFirstChild("HumanoidRootPart")
	if not r or Effets.niveau == 2 or (r.CFrame.Position - cam.CFrame.Position).Magnitude > 110 then
		return
	end
	task.delay(if nom == "Chute" or nom == "Plongeon" then 0.35 else 0.14, function()
		if not r.Parent then
			return
		end
		local sol = r.CFrame.Position * V(1, 0, 1)
		local dir = r.CFrame.LookVector * V(1, 0, 1)
		dir = if dir.Magnitude > 0.05 then dir.Unit else V(0, 0, 1)
		local ou = CFrame.lookAt(sol + dir * 1.6 + V(0, 0.15, 0), sol + dir * 3 + V(0, 0.15, 0)) * CFrame.Angles(-0.5, 0, 0)
		herbe(ou, n)
		if Effets.mouille then
			eau(ou, n)
		end
		if nom == "Glissade" or nom == "Genoux" then
			tracer(CFrame.lookAt(sol + dir * 3.4 + V(0, 0.045, 0), sol + dir * 9 + V(0, 0.045, 0)))
		end
	end)
end
-- La balle frappe fort le sol mouillé
function Effets.rebond(p, v)
	if Effets.mouille and p.Y < 2 and v > 16 and (p - cam.CFrame.Position).Magnitude < 110 then
		eau(N(p.X, 0.15, p.Z), math.clamp(v // 7, 3, 9))
	end
end

------------------------------------------------ sous chaque joueur : quatre ombres sous les projecteurs, une ombre de contact le jour
local ombres = {}
local pas = {} -- éclaboussures et souffle
local function marquer(m, r, t, nuit)
	local o = ombres[m]
	if not o then
		local p, d = aPlat("OmbreJoueur", "", 4)
		o = { p = p, d = d, nuit = nil, vu = t }
		ombres[m] = o
		p.Parent = dossier
	end
	o.vu = t
	if o.nuit ~= nuit then
		o.nuit, o.d.Texture, o.p.Size = nuit, id(if nuit then "ombre4b" else "contact"), if nuit then V(11.5, 0.02, 11.5) else V(4.2, 0.02, 4.2)
	end
	local p = r.CFrame.Position
	o.p.CFrame = N(p.X, 0.06, p.Z)
	o.d.Transparency = math.clamp((p.Y - 3.6) * 0.16, 0, 0.8) + (if nuit then 0.12 else 0.3)
end

------------------------------------------------ fumigènes dans le virage des supporters
local fumigenes = {}
-- `ou` : liste de CFrame ; `c` : couleur du club ; `duree` : secondes
function Effets.fumigene(ou, c, duree)
	if Effets.niveau == 2 then
		return
	end
	for _, x in fumigenes do
		x.p:Destroy()
	end
	table.clear(fumigenes)
	for i, cf in ou do
		local p = Instance.new("Part")
		p.Name, p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow, p.CFrame = "Fumigene", V(1.2, 1, 1.2), 1, true, false, false, false, false, cf
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Rate, e.Lifetime, e.Speed, e.SpreadAngle = FUMEE, if Effets.niveau == 0 then 9 else 5, NumberRange.new(4, 6.5), NumberRange.new(5, 9), Vector2.new(16, 16)
		e.EmissionDirection, e.Acceleration, e.Drag, e.RotSpeed, e.Rotation = Enum.NormalId.Top, V(1.6, 0.6, 0.8), 0.7, NumberRange.new(-18, 18), NumberRange.new(0, 360)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(0.3, 10), NumberSequenceKeypoint.new(1, 21) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(0.4, 0.68), NumberSequenceKeypoint.new(1, 1) })
		e.Color, e.LightInfluence, e.LightEmission, e.Parent = ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.12)), 0.75, 0.1, p
		local l = Instance.new("PointLight") -- lueur fixe : jamais de clignotement
		l.Color, l.Range, l.Brightness, l.Parent = c, 26, 1.6, p
		p.Parent = dossier
		table.insert(fumigenes, { p = p, e = e, l = l, fin = os.clock() + duree + i * 0.4 })
	end
end

------------------------------------------------ halos autour des projecteurs, la nuit et sous la pluie
local halos, halosDe = {}, nil
local function poserHalos()
	local m = workspace:FindFirstChild("Stade") and workspace.Stade:FindFirstChild("Tribunes")
	local cle = Tribunes.heure == "Nuit" and m or nil
	if cle == halosDe then
		return
	end
	halosDe = cle
	for _, h in halos do
		h:Destroy()
	end
	table.clear(halos)
	if not cle then
		return
	end
	local l = {}
	for _, p in cle:GetDescendants() do
		if p.Name == "Projecteur" and p:IsA("BasePart") then
			table.insert(l, p)
		end
	end
	local saut = math.max(1, math.ceil(#l / 28))
	for i = 1, #l, saut do
		local g = Instance.new("BillboardGui")
		g.Name, g.Size, g.LightInfluence, g.Brightness, g.MaxDistance, g.Adornee = "Halo", UDim2.fromScale(30, 30), 0, 1.4, 900, l[i]
		local im = Instance.new("ImageLabel")
		im.Size, im.BackgroundTransparency, im.Image, im.ImageColor3, im.ImageTransparency, im.Parent = UDim2.fromScale(1, 1), 1, "rbxassetid://" .. Images.Halo, Color3.fromRGB(232, 240, 255), 0.45, g
		g.Parent = dossier
		table.insert(halos, g)
	end
end

------------------------------------------------ mise au point et rayons
local flou, rayons = Instance.new("DepthOfFieldEffect"), Instance.new("SunRaysEffect")
flou.Name, flou.Enabled, flou.FarIntensity, flou.NearIntensity, flou.InFocusRadius, flou.Parent = "MiseAuPoint", false, 0, 0, 14, Lighting
rayons.Name, rayons.Intensity, rayons.Spread, rayons.Parent = "Rayons", 0.05, 0.7, Lighting
local force = 0

Effets.niveau, Effets.mouille = 0, false
local tri, avant = 0, nil
-- À chaque image. `gens` : les corps ; `net` : ce que la caméra regarde en gros plan, ou nil ; `gros` : gros plan
function Effets.image(t, dt, gens, niveau, mouille, net, gros)
	Effets.niveau, Effets.mouille = niveau, mouille
	local nuit = Tribunes.heure == "Nuit"
	local oeil = cam.CFrame.Position
	if gens ~= avant then
		avant, tri = gens, 0 -- d'autres corps à l'écran : les ombres des anciens s'en vont tout de suite
	end
	for _, m in gens do
		local r = m.Parent and m:FindFirstChild("HumanoidRootPart")
		if r then
			local p = r.CFrame.Position
			local d = (p - oeil).Magnitude
			if niveau < 2 and d < (if niveau == 0 then 170 else 80) and math.abs(p.X) < 130 and math.abs(p.Z) < 190 then
				marquer(m, r, t, nuit)
				local x = pas[m]
				if not x then
					x = { p = p, eau = 0, air = t + math.random() * 2.5 }
					pas[m] = x
				end
				if mouille and t > x.eau and d < 75 and (p - x.p).Magnitude > 1.6 then
					x.eau, x.p = t + 0.2, p
					eau(N(p.X, 0.12, p.Z), 3)
				end
				local tete = niveau == 0 and (nuit or mouille) and gros and d < 42 and t > x.air and m:FindFirstChild("Head")
				if tete then
					x.air = t + 2.2 + math.random() * 0.8
					souffle(tete.CFrame * N(0, -0.25, -0.75), 4)
				end
			end
		end
	end
	if t > tri then
		tri = t + 0.5
		for m, o in ombres do
			if not m.Parent then -- le corps n'existe plus
				o.p:Destroy()
				ombres[m], pas[m] = nil, nil
			elseif o.vu < t then
				o.p.CFrame = N(0, -50, 0)
			end
		end
		for i = #traces, 1, -1 do
			if t > traces[i].fin then
				table.remove(traces, i).p:Destroy()
			end
		end
		for i = #fumigenes, 1, -1 do
			local x = fumigenes[i]
			if t > x.fin + 7 then
				table.remove(fumigenes, i).p:Destroy()
			elseif t > x.fin then
				x.e.Enabled, x.l.Enabled = false, false
			end
		end
		poserHalos()
		rayons.Enabled = niveau == 0 and not nuit and not mouille
	end
	for _, x in traces do
		x.d.Transparency = math.clamp(1 - (x.fin - t) / 15, 0, 1)
	end
	local voulu = if net and niveau < 2 and R.v.flou then 1 else 0
	force += (voulu - force) * math.min(1, dt * 5)
	flou.Enabled = force > 0.03
	if flou.Enabled then
		flou.FarIntensity, flou.NearIntensity = 0.42 * force, 0.12 * force
		if net then
			flou.FocusDistance = math.clamp((net - oeil).Magnitude, 2, 200)
			flou.InFocusRadius = math.clamp(flou.FocusDistance * 0.55, 7, 40)
		end
	end
end
return Effets
