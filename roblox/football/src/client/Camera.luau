-- Caméra : loin derrière le joueur, posée ; le doigt la tourne ; vue télé ; tour du stade pour le menu et les buts.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local V = Vector3.new
local plat = V(1, 0, 1)
local L = Config.DemiLongueur
local Camera = { mode = 1, secousse = 0, zoom = 0, serre = 0 }
local serre = 0 -- de 0 à 1 : la caméra se rapproche pendant la charge d'un tir
Camera.Modes = { "CAMÉRA : JOUEUR", "CAMÉRA : TÉLÉ", "CAMÉRA : LIBRE" }
local cam = workspace.CurrentCamera
local sens = V(0, 0, 1)
local allure, suivi = 0, nil
Camera.tourne, Camera.repos = 0, 0
local cf, champ = CFrame.lookAt(V(-90, 60, -60), V(0, 0, 0)), 62
function Camera.suivante()
	Camera.mode = Camera.mode % 3 + 1
	return Camera.Modes[Camera.mode]
end
local function aller(cible, vitesse, dt)
	cf = cf:Lerp(cible, 1 - math.exp(-dt * vitesse))
	local h = Camera.secousse
	Camera.secousse = math.max(0, h - dt * 2.2)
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
		aller(CFrame.lookAt(oeil, vise), vitesse(v or 7), dt)
	end
end
-- `r` : ma racine ; `avant` : +1 ou -1, sens d'attaque ; `balle` : position ; `mienne` : j'ai la balle
function Camera.jeu(dt, r, avant, balle, mienne, course, gardien)
	serre += (Camera.serre - serre) * math.min(1, dt * (if Camera.serre > serre then 5 else 3.2))
	Camera.zoom *= math.exp(-dt * 3)
	local vif = if serre > 0.05 or Camera.zoom > 1 then 9 else 2
	if Camera.mode == 3 then
		cam.CameraType = Enum.CameraType.Custom
		champ += (70 - champ) * math.min(1, dt * 5)
		cam.FieldOfView = champ
		cf = cam.CFrame
		return
	end
	local ici = r.CFrame.Position * plat
	if Camera.mode == 2 then
		local vise = ici:Lerp(balle * plat, 0.45)
		champ += (44 - 12 * serre + Camera.zoom - champ) * math.min(1, dt * math.max(5, vif))
		aller(CFrame.lookAt(V(Config.DemiLargeur + 6 + ici.X * 0.2, 52, math.clamp(vise.Z, -L + 30, L - 30)), vise + V(-4, 0, 0)), vitesse(5), dt)
		return
	end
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
	local loin, haut = if gardien then 19 else 25, if gardien then 13 else 11
	loin, haut = loin * (1 - 0.52 * serre), haut * (1 - 0.55 * serre)
	local vise = ici + V(0, 4, 0) + sens * 20
	champ += ((if course then 65 else 61) + Camera.zoom - 15 * serre - champ) * math.min(1, dt * vif)
	suivi = if Camera.net or not suivi then ici else suivi:Lerp(ici, 1 - math.exp(-dt * 7))
	local ecart = suivi - ici
	aller(CFrame.lookAt(suivi - sens * loin + V(0, haut, 0), vise + ecart), vitesse(14), dt)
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
