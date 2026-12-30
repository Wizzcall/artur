-- Le ballon : une physique calculée ici, la même sur le serveur et sur chaque téléphone.
-- Le serveur n'envoie que les frappes ; chacun recalcule la trajectoire, sans saccade.
local Config = require(script.Parent:WaitForChild("Config"))
local L, W, B = Config.DemiLongueur, Config.DemiLargeur, Config.But
local V = Vector3.new
local Balle = { R = 0.95, G = 74, PAS = 1 / 120 }
local R, G = Balle.R, Balle.G
local POTEAU = 0.4
Balle.BordX, Balle.BordZ = W + 11, L + 17 -- panneaux publicitaires

-- Avance la balle { p, v, s } d'un pas ; `s` courbe la trajectoire. Renvoie "Rebond", "Poteau", "Filet" ou nil
function Balle.pas(b, dt)
	local p, v, evenement = b.p, b.v, nil
	local vit = v.Magnitude
	if p.Y <= R + 0.03 and math.abs(v.Y) < 4 then -- elle roule
		local h = V(v.X, 0, v.Z)
		local m = h.Magnitude
		v = if m < 0.6 then Vector3.zero else h * (math.max(0, m - (6.5 + 0.32 * m) * dt) / m)
		b.s *= 1 - 1.5 * dt
	else
		v += V(0, -G * dt, 0) - v * (vit * 0.0016 * dt)
	end
	v += V(v.Z, 0, -v.X) * (b.s * dt)
	local n = p + v * dt
	if n.Y < R then
		n = V(n.X, R, n.Z)
		if v.Y < -4 then
			if v.Y < -14 then
				evenement = "Rebond"
			end
			v = V(v.X * 0.9, -v.Y * 0.56, v.Z * 0.9)
			b.s *= 0.5
		else
			v = V(v.X, 0, v.Z)
		end
	end
	-- Poteaux et barre
	local bout = math.sign(n.Z) * L
	if math.abs(n.Z - bout) < 3 then
		local function heurter(ecart)
			local d = ecart.Magnitude
			if d < R + POTEAU and d > 0.001 then
				local u = ecart / d
				local vn = v:Dot(u)
				if vn < 0 then
					v -= u * (vn * 1.62)
					evenement = "Poteau"
				end
				n += u * (R + POTEAU - d)
			end
		end
		if n.Y < B.hauteur + 1 then
			for _, x in { -B.demi, B.demi } do
				heurter(V(n.X - x, 0, n.Z - bout))
			end
		end
		if math.abs(n.X) < B.demi + 0.5 then
			heurter(V(0, n.Y - B.hauteur, n.Z - bout))
		end
	end
	-- Filets : ils avalent la balle, des deux côtés
	local z = math.abs(n.Z) - L
	if z > 0.8 and z < B.fond + 2 and math.abs(n.X) < B.demi + 1.5 and n.Y < B.hauteur + 1 then
		local dedans = math.abs(p.X) < B.demi and p.Y < B.hauteur
		if dedans then
			local fond = B.fond - n.Y * 0.35 -- le filet penche vers l'arrière
			if z > fond - R or math.abs(n.X) > B.demi - R or n.Y > B.hauteur - R then
				if v.Magnitude > 9 then
					evenement = "Filet"
				end
				n = V(math.clamp(n.X, -B.demi + R, B.demi - R), math.min(n.Y, B.hauteur - R), math.sign(n.Z) * (L + math.min(z, fond - R)))
				v = V(v.X * 0.25, math.min(v.Y, 0) * 0.5, -v.Z * 0.06)
				b.s = 0
			end
		elseif math.abs(p.Z) - L > 0.8 or math.abs(p.X) >= B.demi then
			v = V(-v.X * 0.2, v.Y * 0.4, -v.Z * 0.2)
			n = p
		end
	end
	-- Panneaux
	if math.abs(n.X) > Balle.BordX and n.Y < 60 then
		n, v = V(math.sign(n.X) * Balle.BordX, n.Y, n.Z), V(-v.X * 0.35, v.Y, v.Z * 0.7)
	end
	if math.abs(n.Z) > Balle.BordZ and n.Y < 60 then
		n, v = V(n.X, n.Y, math.sign(n.Z) * Balle.BordZ), V(v.X * 0.7, v.Y, -v.Z * 0.35)
	end
	b.p, b.v = n, v
	return evenement
end
-- Avance de `duree` secondes ; `voir` reçoit les événements
function Balle.avancer(b, duree, voir)
	b.reste = (b.reste or 0) + math.min(duree, 0.5)
	while b.reste >= Balle.PAS do
		b.reste -= Balle.PAS
		local e = Balle.pas(b, Balle.PAS)
		if e and voir then
			voir(e, b)
		end
	end
end
-- Positions futures, une tous les `pas` secondes
function Balle.tracer(b, duree, pas)
	local c, l = { p = b.p, v = b.v, s = b.s }, {}
	for i = 1, math.floor(duree / pas) do
		for _ = 1, 4 do
			Balle.pas(c, pas / 4)
		end
		l[i] = c.p
	end
	return l
end
-- Où et quand la balle franchit-elle le plan z ? (nil si jamais en 2,5 s)
function Balle.franchir(b, z)
	local c = { p = b.p, v = b.v, s = b.s }
	for i = 1, 150 do
		local a = c.p
		Balle.pas(c, 1 / 60)
		if (a.Z - z) * (c.p.Z - z) <= 0 and a.Z ~= c.p.Z then
			return a:Lerp(c.p, (z - a.Z) / (c.p.Z - a.Z)), i / 60
		end
	end
	return nil
end
-- Vitesse de départ pour passer par `cible` : on tire, on mesure l'erreur, on corrige
function Balle.viser(p, cible, vitesse, s)
	local plat = V(1, 0, 1)
	local vise = cible
	local v
	for _ = 1, 6 do
		local d = vise - p
		local h = d * plat
		local dist = math.max(1, h.Magnitude)
		local t = dist / vitesse
		v = h / t + V(0, d.Y / t + G * t / 2, 0)
		local c = { p = p, v = v, s = s }
		local but, n = ((cible - p) * plat).Magnitude, 0
		local avant = c.p
		while ((c.p - p) * plat).Magnitude < but and n < 240 do
			avant = c.p
			local q = c.v
			c.v = q + V(0, -G / 120, 0) - q * (q.Magnitude * 0.0016 / 120) + V(q.Z, 0, -q.X) * (s / 120)
			c.p += c.v / 120
			n += 1
		end
		local a, z = ((avant - p) * plat).Magnitude, ((c.p - p) * plat).Magnitude
		vise += cible - avant:Lerp(c.p, math.clamp((but - a) / math.max(0.001, z - a), 0, 1))
	end
	return v
end
-- Lob : la balle retombe sur `cible` après `t` secondes
function Balle.lober(p, cible, t)
	local d = cible - p
	local v = V(d.X / t, d.Y / t + G * t / 2, d.Z / t)
	local c = { p = p, v = v, s = 0 }
	for _ = 1, 3 do -- corrige l'air
		c = { p = p, v = v }
		for _ = 1, math.floor(t * 60) do
			c.v += V(0, -G / 60, 0) - c.v * (c.v.Magnitude * 0.0016 / 60)
			c.p += c.v / 60
		end
		v += (cible - c.p) / t
	end
	return v
end
-- La balle au pied : poussée devant, au rythme de la course
function Balle.pied(cf, vitesse, t)
	local devant = cf.LookVector * V(1, 0, 1)
	devant = if devant.Magnitude > 0.01 then devant.Unit else V(0, 0, 1)
	local allure = math.clamp(vitesse / 27, 0, 1)
	local ici = cf.Position + devant * (2.1 + allure * (1 + 0.8 * math.abs(math.sin(t * 7))))
	return V(ici.X, R, ici.Z)
end
function Balle.mains(cf, haut)
	return (cf * CFrame.new(0, if haut then 3.4 else 0.4, -1.7)).Position
end
return Balle
