-- Caméra : six vues au choix pendant le jeu, et les plans de la réalisation (tour du stade, travellings, gros plans).
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local V = Vector3.new
local plat = V(1, 0, 1)
local L = Config.DemiLongueur
local Camera = { mode = 1, secousse = 0, zoom = 0, serre = 0 }
local serre = 0 -- de 0 à 1 : la caméra se rapproche pendant la charge d'un tir
Camera.Modes = { "JOUEUR", "PRO", "TÉLÉ", "TACTIQUE", "ACTION", "LIBRE" }
local RECUL = { [1] = { 25, 11, 61 }, [5] = { 14.5, 6, 68 } } -- distance, hauteur, angle derrière le joueur
local cam = workspace.CurrentCamera
local sens = V(0, 0, 1)
local allure, suivi = 0, nil
local visee, chariot = nil, nil -- le cadreur : ce qu'il vise, et où roule sa caméra
Camera.tourne, Camera.repos = 0, 0
local cf, champ = CFrame.lookAt(V(-90, 60, -60), V(0, 0, 0)), 62
function Camera.suivante()
	return Camera.choisir(Camera.mode % #Camera.Modes + 1)
end
function Camera.choisir(n)
	Camera.mode, visee, chariot = math.clamp(n, 1, #Camera.Modes), nil, nil
	return Camera.Modes[Camera.mode]
end
local function aller(cible, vitesse, dt)
	cf = cf:Lerp(cible, 1 - math.exp(-dt * vitesse))
	local h = if Camera.calme then 0 else Camera.secousse
	Camera.secousse = math.max(0, Camera.secousse - dt * 2.2)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = cf * CFrame.new((math.random() - 0.5) * h, (math.random() - 0.5) * h, 0)
	cam.FieldOfView = champ
end
function Camera.versBut(avant)
	sens, allure, Camera.repos = V(0, 0, avant), 0, 0
end
function Camera.couper() -- coupe franche, comme à la télé
	Camera.net = true
end
local function vitesse(v)
	if Camera.net then
		Camera.net = false
		return 1000
	end
	return v
end
-- Plan large qui tourne lentement
function Camera.survol(t, dt, centre, rayon, hauteur, allure)
	champ = 58
	local a = t * (allure or 0.06)
	local c = centre or V(0, 0, 0)
	aller(CFrame.lookAt(c + V(math.cos(a) * rayon, hauteur, math.sin(a) * rayon), c + V(0, 3, 0)), vitesse(3), dt)
end
function Camera.fixe(oeil, vise, dt, angle, v)
	champ += ((angle or 50) - champ) * math.min(1, dt * 6)
	if (vise - oeil).Magnitude > 0.5 then
		local cible = CFrame.lookAt(oeil, vise)
		if not Camera.calme and champ < 60 then -- caméra à l'épaule : elle respire un peu
			local t, k = os.clock(), champ / 50 * 0.0042
			cible *= CFrame.Angles(math.noise(t * 0.55, 1.5) * k * 2, math.noise(t * 0.45, 7.5) * k * 2, math.noise(t * 0.35, 3.5) * k)
		end
		aller(cible, vitesse(v or 7), dt)
	end
end
-- Plan entièrement réglé par une mise en scène
function Camera.poser(cible, angle)
	cf, champ = cible, angle
	aller(cible, 1000, 1)
end
-- `r` : ma racine ; `avant` : +1 ou -1, sens d'attaque ; `balle` : position ; `mienne` : j'ai la balle
function Camera.jeu(dt, r, avant, balle, mienne, course, gardien)
	serre += (Camera.serre - serre) * math.min(1, dt * (if Camera.serre > serre then 5 else 3.2))
	Camera.zoom *= math.exp(-dt * 3)
	local vif = if serre > 0.05 or Camera.zoom > 1 then 9 else 2
	if Camera.mode == 6 then
		cam.CameraType = Enum.CameraType.Custom
		champ += (70 - champ) * math.min(1, dt * 5)
		cam.FieldOfView = champ
		cf = cam.CFrame
		return
	end
	local ici = r.CFrame.Position * plat
	if Camera.net then
		visee, chariot = nil, nil
	end
	if Camera.mode >= 2 and Camera.mode <= 4 then
		local b = balle * plat
		local loin = (b - ici).Magnitude
		if Camera.mode == 3 then
			-- Télé : en haut de la tribune ; le cadreur anticipe, zoome quand l'action se resserre
			local vise = ici:Lerp(b, 0.55) + V(0, 0, avant * 5)
			visee = if visee then visee:Lerp(vise, 1 - math.exp(-dt * 3.4)) else vise
			local z = math.clamp(visee.Z * 0.82, -L + 34, L - 34)
			chariot = if chariot then chariot + (z - chariot) * (1 - math.exp(-dt * 1.5)) else z
			local large = 30 + math.min(16, loin * 0.22) - 9 * serre + Camera.zoom
			champ += (large - champ) * math.min(1, dt * math.max(1.6, vif))
			aller(CFrame.lookAt(V(Config.DemiLargeur + 8 + visee.X * 0.15, 50, chariot), visee + V(-3, 1, 0)), vitesse(16), dt)
		elseif Camera.mode == 2 then
			-- Pro : dans l'axe de l'attaque, assez haut pour lire les appels ; recule si la balle s'éloigne
			local devant = (b - ici) * avant
			local vise = ici + V((b.X - ici.X) * 0.28, 0, math.clamp(b.Z - ici.Z, -16, 30) * 0.3)
			visee = if visee then visee:Lerp(vise, 1 - math.exp(-dt * 5)) else vise
			local recul = (34 + math.clamp(-devant.Z, 0, 40) * 0.55 + math.min(10, loin * 0.1)) * (1 - 0.35 * serre)
			chariot = if chariot then chariot + (recul - chariot) * (1 - math.exp(-dt * 2.4)) else recul
			champ += ((if course then 56 else 53) + Camera.zoom - 9 * serre - champ) * math.min(1, dt * vif)
			aller(CFrame.lookAt(visee + V(0, chariot * 0.56, -avant * chariot), visee + V(0, 2, avant * 14)), vitesse(18), dt)
		else
			-- Tactique : tout le bloc, vu de derrière
			local e = (b - ici) * 0.5
			local vise = V(ici.X * 0.8 + math.clamp(e.X, -26, 26), 0, ici.Z + math.clamp(e.Z, -22, 22)) -- jamais au point de me perdre
			visee = if visee then visee:Lerp(vise, 1 - math.exp(-dt * 3)) else vise
			champ += (50 + Camera.zoom * 0.5 - 6 * serre - champ) * math.min(1, dt * vif)
			aller(CFrame.lookAt(visee + V(0, 62, -avant * 58), visee + V(0, 0, avant * 12)), vitesse(16), dt)
		end
		return
	end
	local vue = RECUL[Camera.mode] or RECUL[1]
	-- Derrière le joueur, loin et posée : elle tourne lentement, et seulement quand l'action sort du cadre
	Camera.repos = math.max(0, (Camera.repos or 0) - dt)
	if Camera.tourne ~= 0 then
		sens = CFrame.Angles(0, Camera.tourne, 0) * sens
		Camera.tourne, Camera.repos = 0, 3
		allure = 0
	elseif Camera.repos <= 0 then
		local versBalle = (balle - ici) * plat
		local versBut = (V(0, 0, L * avant) - ici) * plat
		local voulu = if mienne or versBalle.Magnitude < 9 then (V(0, 0, avant) + versBut.Unit * 0.6) else versBalle.Unit + V(0, 0, avant) * (if gardien then 0.5 else 0.35)
		if voulu.Magnitude > 0.15 then
			voulu = voulu.Unit
			local a = math.atan2(voulu.X, voulu.Z) - math.atan2(sens.X, sens.Z)
			a = (a + math.pi) % (2 * math.pi) - math.pi
			local marge = if mienne then 0.3 else 0.42
			local trop = if math.abs(a) > marge then a - math.sign(a) * marge * 0.6 else 0
			local v = math.clamp(trop * 1.3, -1.15, 1.15)
			allure += (v - allure) * math.min(1, dt * 2.5)
			sens = CFrame.Angles(0, allure * dt, 0) * sens
		end
	end
	local loin, haut = if gardien then 19 else vue[1], if gardien then 13 else vue[2]
	loin, haut = loin * (1 - 0.52 * serre), haut * (1 - 0.55 * serre)
	local vise = ici + V(0, 4, 0) + sens * 20
	champ += (vue[3] + (if course then 4 else 0) + Camera.zoom - 15 * serre - champ) * math.min(1, dt * vif)
	suivi = if Camera.net or not suivi then ici else suivi:Lerp(ici, 1 - math.exp(-dt * 7))
	local ecart = suivi - ici
	aller(CFrame.lookAt(suivi - sens * loin + V(0, haut, 0), vise + ecart), vitesse(14), dt)
end
-- L'arbitre : derrière lui, tournée vers le jeu ; la caméra devance un peu la balle
local loinA = 18
function Camera.arbitre(dt, r, balle, course)
	if Camera.mode == 3 or Camera.mode == 4 or Camera.mode == 6 then
		return Camera.jeu(dt, r, 1, balle, false, course, false)
	end
	local ici = r.CFrame.Position * plat
	Camera.repos = math.max(0, (Camera.repos or 0) - dt)
	local vers = (balle - ici) * plat
	if Camera.tourne ~= 0 then
		sens = CFrame.Angles(0, Camera.tourne, 0) * sens
		Camera.tourne, Camera.repos = 0, 2.5
	elseif Camera.repos <= 0 and vers.Magnitude > 4 then
		local v = vers.Unit
		local a = math.atan2(v.X, v.Z) - math.atan2(sens.X, sens.Z)
		a = (a + math.pi) % (2 * math.pi) - math.pi
		sens = CFrame.Angles(0, a * (if Camera.net then 1 else 1 - math.exp(-dt * 2.6)), 0) * sens
	end
	local recul = if Camera.mode == 5 then 11 elseif Camera.mode == 2 then 26 else 18
	loinA += (recul - loinA) * math.min(1, dt * 4)
	suivi = if Camera.net or not suivi then ici else suivi:Lerp(ici, 1 - math.exp(-dt * 8))
	local loin = math.clamp(vers.Magnitude, 14, 70)
	champ += (62 - loin * 0.16 + (if course then 4 else 0) - champ) * math.min(1, dt * 2.5)
	aller(CFrame.lookAt(suivi - sens * loinA + V(0, loinA * 0.45, 0), suivi + sens * (loin * 0.7 + 6) + V(0, 2, 0)), vitesse(14), dt)
end
-- La frappe part : la vue s'ouvre d'un coup et tremble
function Camera.choc()
	Camera.serre, serre, Camera.zoom, Camera.secousse = 0, 0.25, 26, 1.1
end
-- Glisser le doigt sur la pelouse tourne la vue
function Camera.glisser(dx)
	Camera.tourne -= dx * 0.0055
end
return Camera
