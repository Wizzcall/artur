-- Le ralenti des buts : les cinq dernières secondes, rejouées avec des doubles des joueurs.
local Style = require(script.Parent:WaitForChild("Style"))
local Gestes = require(script.Parent:WaitForChild("Gestes"))
local Ballon = require(script.Parent:WaitForChild("Ballon"))
local Camera = require(script.Parent:WaitForChild("Camera"))
local V = Vector3.new
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Ralenti = { actif = false }
local DUREE, PAS = 5, 1 / 30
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
	local piste
	pcall(function()
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://913376220"
		piste = (h:FindFirstChildOfClass("Animator") or h):LoadAnimation(a)
		piste.Looped = true
	end)
	return { m = c, piste = piste }
end
-- Rejoue jusqu'à `fin` (heure du but). `encore()` devient faux si la partie reprend. Rend la main quand c'est fini.
function Ralenti.jouer(but, corps, encore, but3d)
	local film, actes = table.clone(images), table.clone(gestes)
	if #film < 40 then
		return
	end
	Ralenti.actif = true
	for id = 1, 2 * Config.Joueurs do
		local m = corps(id)
		if m then
			Gestes.redresser(m)
		end
	end
	local doubles, caches = {}, {}
	local ok, err = pcall(function()
		for id = 1, 2 * Config.Joueurs do
			local m = corps(id)
			if m and m:FindFirstChild("HumanoidRootPart") then
				doubles[id] = doubler(m)
				cacher(m, true)
				table.insert(caches, m)
			end
		end
		Camera.couper()
		local t = math.max(film[1].t, but - 3.4)
		local fin = math.min(film[#film].t, but + 0.7)
		local k, cote = 1, if but3d.X >= 0 then 1 else -1
		local avant = {}
		while t < fin and encore() do
			local dt = task.wait()
			local lent = if t > but - 1.1 then 0.34 else 0.72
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
					local v = if avant[id] then (ici.Position - avant[id]).Magnitude / math.max(0.001, dt) else 0
					avant[id] = ici.Position
					if d.piste then
						if v > 1.5 and not d.piste.IsPlaying then
							d.piste:Play()
						elseif v <= 1.5 then
							d.piste:Stop()
						end
						d.piste:AdjustSpeed(math.max(0.2, v / 21))
					end
				end
			end
			for _, g in actes do
				if g.t > ta and g.t <= t and doubles[g.id] then
					Gestes.jouer(doubles[g.id].m, g.nom, g.cote)
				end
			end
			local p = a.b:Lerp(z.b, u)
			Ballon.placer(p)
			local s = math.sign(but3d.Z)
			if t < but - 1.1 then -- suit l'action de côté, au ras du sol
				Camera.fixe(V(p.X + 30 * cote, 7, p.Z - 20 * s), p + V(0, 2, 0), dt, 46, 6)
			else -- derrière le filet
				Camera.fixe(V(9 * cote, 7.5, but3d.Z + s * 15), p, dt, 60, 9)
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
return Ralenti
