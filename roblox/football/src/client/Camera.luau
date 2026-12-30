-- Caméra : derrière le joueur et tournée vers l'action ; vue télé ; tour du stade pour le menu et les buts.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local V = Vector3.new
local plat = V(1, 0, 1)
local L = Config.DemiLongueur
local Camera = { mode = 1, secousse = 0, zoom = 0 }
Camera.Modes = { "CAMÉRA : JOUEUR", "CAMÉRA : TÉLÉ", "CAMÉRA : LIBRE" }
local cam = workspace.CurrentCamera
local sens = V(0, 0, 1)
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
		champ += (40 - champ) * math.min(1, dt * 5)
		aller(CFrame.lookAt(V(-math.clamp(ici.X * -0.2, -12, 12) + 98, 60, math.clamp(vise.Z, -L + 20, L - 20)), vise + V(-4, 0, 0)), vitesse(5), dt)
		return
	end
	local cage = V(0, 0, L * avant)
	local versBut = (cage - ici) * plat
	versBut = if versBut.Magnitude > 12 then versBut.Unit else V(0, 0, avant)
	local versBalle = (balle - ici) * plat
	local d = versBalle.Magnitude
	local voulu
	if mienne then
		voulu = (versBut + V(0, 0, avant) * 0.5).Unit
	elseif d > 7 then
		local m = versBalle.Unit + (if gardien then V(0, 0, avant) * 0.8 else versBut * 0.3)
		voulu = if m.Magnitude > 0.15 then m.Unit else versBalle.Unit
	end
	if voulu then -- tourne à vitesse limitée : le joystick reste prévisible
		local a = math.atan2(voulu.X, voulu.Z) - math.atan2(sens.X, sens.Z)
		a = (a + math.pi) % (2 * math.pi) - math.pi
		local pas = math.clamp(a * dt * (if mienne then 1.9 else 2.6), -dt * 2.6, dt * 2.6)
		sens = CFrame.Angles(0, pas, 0) * sens
	end
	local loin = if gardien then 14 else 21 + math.clamp(d * 0.07, 0, 6) -- le gardien voit par-dessus la barre
	local vise = ici + V(0, 4.5, 0) + sens * (14 + math.clamp(d * 0.12, 0, 9))
	champ += ((if course then 74 else 68) + Camera.zoom - champ) * math.min(1, dt * 5)
	aller(CFrame.lookAt(ici - sens * loin + V(0, if gardien then 15 else 11.5, 0), vise), vitesse(11), dt)
end
return Camera
