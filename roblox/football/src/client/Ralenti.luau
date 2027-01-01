-- Le ralenti des buts : les cinq dernières secondes, rejouées avec des doubles des joueurs.
local Style = require(script.Parent:WaitForChild("Style"))
local Gestes = require(script.Parent:WaitForChild("Gestes"))
local Ballon = require(script.Parent:WaitForChild("Ballon"))
local Camera = require(script.Parent:WaitForChild("Camera"))
local V = Vector3.new
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Ralenti = { actif = false, gens = {}, vise = nil } -- gens : les corps du ralenti ; vise : ce que la caméra regarde
local DUREE, PAS = 12, 1 / 30 -- assez long pour revoir une faute après un but
local images, gestes = {}, {}
local dernier = 0
function Ralenti.geste(id, nom, cote)
	table.insert(gestes, { t = os.clock(), id = id, nom = nom, cote = cote })
	if #gestes > 80 then
		table.remove(gestes, 1)
	end
end
function Ralenti.enregistrer(corps)
	local t = os.clock()
	if t < dernier + PAS or Ralenti.actif then
		return
	end
	dernier = t
	local i = { t = t, b = Ballon.p, c = {} }
	for id = 1, 2 * Config.Joueurs do
		local m = corps(id)
		local r = m and m:FindFirstChild("HumanoidRootPart")
		if r then
			i.c[id] = r.CFrame
		end
	end
	table.insert(images, i)
	while #images > 0 and images[1].t < t - DUREE do
		table.remove(images, 1)
	end
end
local function cacher(m, oui)
	for _, o in m:GetDescendants() do
		if o:IsA("BasePart") then
			o.LocalTransparencyModifier = if oui then 1 else 0
		elseif o:IsA("SurfaceGui") or o:IsA("BillboardGui") then
			o.Enabled = not oui
		end
	end
end
local function doubler(m)
	m.Archivable = true
	local c = m:Clone()
	for _, o in c:GetDescendants() do
		if o:IsA("LuaSourceContainer") or o:IsA("BillboardGui") or o:IsA("Trail") then
			o:Destroy()
		end
	end
	c:SetAttribute("Num", nil)
	c.Name = "Double"
	c.HumanoidRootPart.Anchored = true
	local h = c:FindFirstChildOfClass("Humanoid")
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	c.Parent = workspace
	return { m = c }
end
-- Rejoue jusqu'à `fin` (heure du but). `encore()` devient faux si la partie reprend. Rend la main quand c'est fini.
local numero = 0
local garde = nil -- l'action mise de côté au coup de sifflet
function Ralenti.garder()
	garde = { film = table.clone(images), actes = table.clone(gestes) }
end
-- `video` = { film, actes, lieu, angle } : l'arbitre revoit une action, au plus près
function Ralenti.jouer(but, corps, encore, but3d, video)
	local film, actes = if video then video.film else table.clone(images), if video then video.actes else table.clone(gestes)
	if #film < 40 then
		return
	end
	Ralenti.actif = true
	numero = numero % 3 + 1
	local plan, coupe = numero, false -- trois réalisations, à tour de rôle
	for id = 1, 2 * Config.Joueurs do
		local m = corps(id)
		if m then
			Gestes.redresser(m)
		end
	end
	local doubles, caches = {}, {}
	Ralenti.gens, Ralenti.vise = {}, but3d
	local ok, err = pcall(function()
		for id = 1, 2 * Config.Joueurs do
			local m = corps(id)
			if m and m:FindFirstChild("HumanoidRootPart") then
				doubles[id] = doubler(m)
				table.insert(Ralenti.gens, doubles[id].m)
				cacher(m, true)
				table.insert(caches, m)
			end
		end
		Camera.couper()
		local t = math.max(film[1].t, but - (if video then 1.5 else 2.2))
		local fin = math.min(film[#film].t, but + (if video then 1.1 else 0.7))
		local k, cote = 1, if but3d.X >= 0 then 1 else -1
		while t < fin and encore() do
			local dt = task.wait()
			local lent = if video then (if math.abs(t - but) < 0.45 then 0.2 else 0.5) elseif t > but - 1.1 then 0.34 else 0.72
			local ta = t
			t += dt * lent
			while k < #film - 1 and film[k + 1].t < t do
				k += 1
			end
			local a, z = film[k], film[k + 1]
			local u = math.clamp((t - a.t) / math.max(0.001, z.t - a.t), 0, 1)
			for id, d in doubles do
				local x, y = a.c[id], z.c[id]
				if x and y then
					local ici = x:Lerp(y, u)
					d.m:PivotTo(ici)
					Gestes.vivre(d.m, dt * lent, a.b)
				end
			end
			for _, g in actes do
				if g.t > ta and g.t <= t and doubles[g.id] then
					Gestes.jouer(doubles[g.id].m, g.nom, g.cote)
				end
			end
			local p = a.b:Lerp(z.b, u)
			Ballon.placer(p)
			Ralenti.vise = if video then video.lieu else p
			local s = math.sign(but3d.Z)
			local proche = t >= but - 1.1
			if video then -- deux angles serrés sur le contact
				local l = video.lieu:Lerp(V(p.X, 0, p.Z), 0.25)
				local h = if video.angle == 1 then V(13 * cote, 4.2, 9 * s) else V(-11 * cote, 9.5, -12 * s)
				Camera.fixe(l + h, l + V(0, 1.8, 0), dt, if video.angle == 1 then 44 else 40, 9)
			elseif plan == 1 then
				if not proche then -- suit l'action de côté, au ras du sol
					Camera.fixe(V(p.X + 30 * cote, 7, p.Z - 20 * s), p + V(0, 2, 0), dt, 46, 6)
				else -- derrière le filet
					Camera.fixe(V(9 * cote, 7.5, but3d.Z + s * 15), p, dt, 60, 9)
				end
			elseif plan == 2 then
				if not proche then -- caméra sur câble, au-dessus de l'action
					Camera.fixe(V(p.X * 0.8, 34, p.Z - 30 * s), p + V(0, 0, 8 * s), dt, 48, 5)
				else -- sur la ligne de but, à côté du poteau
					Camera.fixe(V(-26 * cote, 5, but3d.Z - s * 3), p, dt, 44, 10)
				end
			else
				if not proche then -- à l'épaule, derrière le tireur
					Camera.fixe(V(p.X - 5 * cote, 4.6, p.Z - 17 * s), p + V(0, 2.5, 12 * s), dt, 58, 7)
				else -- grue dans la surface
					Camera.fixe(V(24 * cote, 15, but3d.Z - s * 34), p, dt, 38, 9)
				end
			end
			if proche and not coupe and not video then
				coupe = true
				Camera.couper()
			end
		end
	end)
	for _, m in caches do
		if m.Parent then
			cacher(m, false)
		end
	end
	for _, d in doubles do
		d.m:Destroy()
	end
	Ralenti.actif = false
	Camera.couper()
	if not ok then
		warn("[Football] Ralenti :", err)
	end
end
function Ralenti.revoir(age, corps, lieu, encore)
	local quand = os.clock() - age
	local g = garde
	garde = nil
	if not g or #g.film < 40 or g.film[1].t > quand - 0.4 or g.film[#g.film].t < quand then
		g = { film = table.clone(images), actes = table.clone(gestes) }
	end
	for angle = 1, 2 do
		if #g.film >= 40 and encore() then
			Ralenti.jouer(quand, corps, encore, lieu, { film = g.film, actes = g.actes, lieu = lieu, angle = angle })
		end
	end
end
return Ralenti
