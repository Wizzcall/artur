-- Le screamer : elle te saisit, puis l'une des trois mises en scène (guet, bond, pas) avant que sa gueule se déchire.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Monstre = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Monstre"))
local Sons = require(script.Parent:WaitForChild("Sons"))

local Screamer = {}
Screamer.actif = false

local SCENE = CFrame.new(0, 3000, 0) -- loin de tout : seul son visage est éclairé
local rgb = Color3.fromRGB
local modele, corps, basse, face, vibration

-- Ce que cache la mascotte : le masque s'ouvre sur des yeux humains et une gueule pleine d'aiguilles
local function defigurer()
	local alea = Random.new(3)
	local tete, machoire = modele:FindFirstChild("Tete"), modele:FindFirstChild("Machoire")
	local CACHES = { Babine = true, Moustache = true, Dent = true, Pupille = true, Orbite = true, Nez = true, Langue = true, Coulure = true, Museau = true, Palais = true, Menton = true, Bouton = true, Sang = true, Touffe = false }
	for _, p in modele:GetChildren() do
		if CACHES[p.Name] then
			p.Transparency = 1
		elseif p:IsA("BasePart") then -- peluche noircie, presque sans couleur
			local c = p.Color
			local g = (c.R + c.G + c.B) / 3
			p.Color = Color3.new(g * 0.62 + c.R * 0.16, g * 0.62 + c.G * 0.06, g * 0.62 + c.B * 0.05)
		end
	end
	local function boule(parent, x, y, z, rx, ry, rz, couleur, r, brillant, vide)
		local p = Instance.new("Part")
		p.Name = "Horreur"
		p.Size = Vector3.new(rx, ry, rz) * 2
		p.Color = couleur
		p.Material = if vide then Enum.Material.Neon elseif brillant then Enum.Material.Glass else Enum.Material.Fabric
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, false
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		local w = Instance.new("Weld")
		w.Name = "Joint"
		w.Part0, w.Part1, w.C0 = parent, p, CFrame.new(x, y, z) * (r or CFrame.new())
		w.Parent = p
		p.CFrame = parent.CFrame * w.C0
		p.Parent = modele
		return p
	end
	local NOIR, VIANDE, OS = rgb(2, 1, 2), rgb(46, 5, 6), rgb(176, 160, 118)
	for _, x in { -1, 1 } do
		boule(tete, 0.3 * x, 1.13, -0.6, 0.25, 0.3, 0.2, NOIR, nil, false, true)
		-- Œil humain écarquillé, pupille en tête d'épingle : il ne cligne jamais
		boule(tete, 0.29 * x, 1.12, -0.7, 0.155, 0.165, 0.13, rgb(186, 176, 150), nil, true)
		boule(tete, 0.275 * x, 1.12, -0.815, 0.052, 0.055, 0.025, rgb(120, 22, 14), nil, true)
		boule(tete, 0.272 * x, 1.12, -0.835, 0.021, 0.024, 0.014, NOIR, nil, false, true)
		for i = 1, 9 do -- veines éclatées
			local a = i * 0.7 + x + alea:NextNumber(-0.3, 0.3)
			boule(tete, 0.29 * x + math.cos(a) * 0.115, 1.12 + math.sin(a) * 0.12, -0.778, alea:NextNumber(0.02, 0.045), 0.0035, 0.012, rgb(130, 14, 12), CFrame.Angles(0, 0, a + alea:NextNumber(-0.4, 0.4)))
		end
		-- Larmes de sang, joues fendues jusqu'aux oreilles
		for i = 0, 2 do
			boule(tete, (0.2 + i * 0.09) * x, 0.72 - i * 0.05, -0.7 + i * 0.05, 0.016, 0.24 + i * 0.05, 0.03, rgb(58, 4, 5), nil, true)
		end
		boule(tete, 0.43 * x, 0.36, -0.42, 0.07, 0.36, 0.22, VIANDE, CFrame.Angles(0, 0, 0.5 * x), true)
		for i = 0, 4 do -- peau qui s'étire entre les deux mâchoires
			boule(tete, (0.36 + i * 0.035) * x, 0.1 - i * 0.05, -0.62 + i * 0.09, 0.012, 0.42, 0.018, rgb(92, 18, 16), CFrame.Angles(0, 0, 0.1 * x), true)
		end
	end
	-- Trou du nez arraché, gencives, gorge sans fond
	boule(tete, 0, 0.8, -0.74, 0.1, 0.13, 0.07, NOIR, nil, false, true)
	boule(tete, 0, 0.52, -0.62, 0.4, 0.085, 0.24, VIANDE, nil, true)
	boule(tete, 0, 0.02, -0.34, 0.38, 0.66, 0.22, NOIR, nil, false, true)
	boule(machoire, 0, -0.16, -0.52, 0.4, 0.15, 0.42, rgb(26, 20, 18))
	boule(machoire, 0, -0.06, -0.56, 0.36, 0.11, 0.36, VIANDE, nil, true)
	boule(machoire, 0.05, 0.05, -0.62, 0.11, 0.05, 0.36, rgb(96, 24, 26), CFrame.Angles(0.35, 0.1, 0), true)
	for rang = 0, 1 do -- deux rangées d'aiguilles
		for i = -7, 7 do
			local a = i * 0.19
			local r = 0.38 - rang * 0.1
			local teinte = if alea:NextNumber(0, 1) < 0.35 then rgb(112, 84, 48) else OS
			local haut, bas = alea:NextNumber(0.16, 0.32), alea:NextNumber(0.14, 0.3)
			boule(tete, r * math.sin(a), 0.44 - haut, -0.42 - r * 1.05 * math.cos(a), 0.026, haut, 0.026, teinte, CFrame.Angles(alea:NextNumber(-0.2, 0.1), 0, alea:NextNumber(-0.16, 0.16)), true)
			boule(machoire, r * math.sin(a), bas - 0.02, -0.52 - r * 0.95 * math.cos(a), 0.025, bas, 0.025, teinte, CFrame.Angles(alea:NextNumber(-0.1, 0.2), 0, alea:NextNumber(-0.16, 0.16)), true)
		end
	end
	for i = 1, 5 do -- filets de bave
		boule(tete, alea:NextNumber(-0.26, 0.26), 0, -0.76, 0.006, alea:NextNumber(0.3, 0.55), 0.006, rgb(150, 120, 110), nil, true)
	end
end

local function preparer()
	modele, corps = Monstre.construire()
	corps.Anchored = true
	corps.CFrame = SCENE + Vector3.new(0, 0, 400)
	defigurer()
	local function lampe(x, y, z, couleur, portee)
		local support = Instance.new("Part")
		support.Anchored, support.CanCollide, support.Transparency = true, false, 1
		support.Size = Vector3.new(0.2, 0.2, 0.2)
		support.CFrame = SCENE * CFrame.new(x, y, z)
		support.Parent = modele
		local l = Instance.new("PointLight")
		l.Color, l.Range = couleur, portee
		l.Parent = support
		return l
	end
	basse = lampe(0.7, -1.3, -0.4, rgb(214, 224, 206), 9) -- lueur froide par-dessous : orbites et dents ressortent
	face = lampe(-1.9, 1.5, -1.2, rgb(255, 34, 22), 7)
	modele.Parent = workspace
	pcall(function() -- le téléphone vibre avec le cri
		vibration = Instance.new("HapticEffect")
		vibration.Type = Enum.HapticEffectType.GameplayExplosion
		vibration.Parent = workspace
	end)
end

local function joint(nom, cf)
	modele:FindFirstChild(nom).Joint.C0 = cf
end

-- Pose du visage. p : 0 loin -> 1 collé à la caméra -> 2 dans sa gorge ; ouverture : 0 -> 1
function Screamer.poser(camera, p, ouverture, t, secousse, renverse)
	local avale = math.max(0, p - 1)
	p = math.min(1, p)
	local distance = 7.4 - 5.95 * p - 1.2 * avale
	-- Le corps fait face à la caméra (+Z) ; le cadre descend vers la gueule à mesure qu'elle s'ouvre
	corps.CFrame = SCENE * CFrame.new(0, -3.45 + 0.72 * ouverture + 0.1 * avale, -distance - 0.9) * CFrame.Angles(0, math.pi, 0)
	local penche = 0.3 + math.sin(t * 47) * 0.12 * secousse - 0.12 * p
	joint("Tete", CFrame.new(0, 2.6, -0.35) * CFrame.Angles(0.12 * ouverture + math.sin(t * 61) * 0.05 * secousse, math.sin(t * 53) * 0.1 * secousse, penche))
	joint("Machoire", CFrame.new(0, 0.2 - 0.42 * ouverture, -0.12) * CFrame.Angles(-0.05 - 0.62 * ouverture, 0, 0.12 * ouverture))
	for nom, x in { G = -1, D = 1 } do -- les griffes se referment de chaque côté du cadre
		joint("Bras" .. nom, CFrame.new(0.98 * x, 1.98, -0.13) * CFrame.Angles(0.75, 0, 0.62 * x))
		joint("AvantBras" .. nom, CFrame.new(0, -1.92, 0) * CFrame.Angles(1.95 + 0.1 * p + math.sin(t * 43 + x) * 0.05 * secousse, 0, 0.1 * x))
	end
	local function bruit()
		return (math.random() - 0.5) * secousse
	end
	camera.CFrame = SCENE * CFrame.new(bruit() * 0.1, bruit() * 0.1, 0) * CFrame.Angles(bruit() * 0.06, bruit() * 0.06, bruit() * 0.14 + (if renverse then math.pi else 0))
	camera.FieldOfView = 60 + 18 * p
	camera.Focus = SCENE
end

-- Immobile dans le noir, tête cassée sur le côté : on distingue juste assez pour comprendre qu'elle regarde
function Screamer.guetter(camera, distance, cote)
	corps.CFrame = SCENE * CFrame.new(0.5 * cote, -3.3, -distance) * CFrame.Angles(0, math.pi, 0)
	joint("Tete", CFrame.new(0, 2.6, -0.35) * CFrame.Angles(0.1, 0, 0.62 * cote))
	joint("Machoire", CFrame.new(0, 0.2, -0.12) * CFrame.Angles(-0.12, 0, 0))
	for nom, x in { G = -1, D = 1 } do
		joint("Bras" .. nom, CFrame.new(0.98 * x, 1.98, -0.13) * CFrame.Angles(0.06, 0, 0.1 * x))
		joint("AvantBras" .. nom, CFrame.new(0, -1.92, 0) * CFrame.Angles(0.15, 0, -0.04 * x))
	end
	camera.CFrame, camera.FieldOfView, camera.Focus = SCENE, 58, SCENE
end

-- Un assaut : bond en 0,1 s, la gueule se déchire. `avale` : elle finit par engloutir la caméra.
local function assaut(noir, camera, duree, elan, renverse, avale)
	Sons.jouer("Hurlement", 2.8)
	Sons.jouer("Crissement", 1.7, 0.92)
	Sons.jouer("Cri", 2.8, 0.94)
	Sons.jouer("CriMonstre", 3.4, 0.8)
	Sons.jouer("Sursaut", 1.8)
	Sons.jouer("Chute", 2.2, 0.6)
	pcall(function()
		vibration:Play()
	end)
	basse.Range, face.Range = 9, 7
	noir.BackgroundTransparency = 1
	local debut = os.clock()
	while true do
		local t = os.clock() - debut
		if t >= duree then
			break
		end
		local reste = duree - t
		local p = if t < 0.1 then elan + (0.86 - elan) * t / 0.1 else 0.86 + 0.14 * (t - 0.1) / duree
		if avale and reste < 0.4 then
			p = 1 + (0.4 - reste) / 0.4
		end
		-- Elle mord dans le vide, de plus en plus près
		local ouverture = math.clamp((t - 0.06) / 0.16, 0, 1) * (0.86 + math.sin(t * 27) * 0.14)
		-- La secousse frappe au bond, retombe, puis remonte jusqu'à la fin
		local secousse = 0.75 + 1.1 * math.exp(-t * 7) + 0.5 * t / duree
		Screamer.poser(camera, p, ouverture, t, secousse, renverse)
		camera.FieldOfView += 16 * math.exp(-t * 9)
		basse.Brightness = 2.3 + math.sin(t * 31) * 0.4
		face.Brightness = 1.9
		-- Une seule coupure brève (pas de stroboscope, pour les joueurs photosensibles)
		noir.BackgroundTransparency = if avale and t > duree * 0.5 and t < duree * 0.5 + 0.1 then 0 else 1
		RunService.RenderStepped:Wait()
	end
	noir.BackgroundTransparency = 0
end

-- Trois mises en scène, jamais deux fois la même de suite : impossible de s'y habituer.
local SCENES = {}
-- Elle est là, immobile. Noir. Plus près. Le nombre d'apparitions change à chaque fois.
function SCENES.Guet(noir, camera)
	Sons.jouer("Os", 0.9)
	task.wait(0.5)
	Sons.silence()
	task.wait(0.35 + math.random() * 0.4)
	local cote = if math.random() < 0.5 then -1 else 1
	for i = 1, math.random(1, 3) do
		cote = -cote
		Screamer.guetter(camera, 13 - i * 2.9, cote)
		basse.Range, face.Range = 24, 20
		basse.Brightness, face.Brightness = 0.55 + i * 0.12, 0.5
		noir.BackgroundTransparency = 0.12
		Sons.jouer("Souffle", 0.7 + i * 0.3, 0.8)
		task.wait(0.55 + math.random() * 0.4)
		noir.BackgroundTransparency = 0
		Sons.obtenir("Souffle"):Stop() -- elle retient son souffle
		task.wait(0.4 + math.random() * 0.35)
	end
	assaut(noir, camera, 2.3, 0, math.random() < 0.25, true)
end
-- Pas le temps de comprendre : un battement de silence, et elle est sur toi. Puis le calme... et elle revient.
function SCENES.Bond(noir, camera)
	task.wait(0.16)
	Sons.silence()
	task.wait(0.14)
	assaut(noir, camera, 1.15, 0, false, false)
	Sons.silence()
	task.wait(0.75 + math.random() * 0.7) -- on croit que c'est fini
	assaut(noir, camera, 1.5, 0.45, true, true)
end
-- Ses pas tournent autour de toi dans le noir. Ils s'arrêtent. Juste devant.
function SCENES.Pas(noir, camera)
	task.wait(0.45)
	Sons.silence()
	task.wait(0.5)
	for i = 1, 4 do
		Sons.jouer("Chute", 0.5 + i * 0.45, 0.72 + i * 0.03)
		task.wait(0.62 - i * 0.07)
	end
	Sons.silence()
	task.wait(0.7 + math.random() * 0.5)
	Screamer.guetter(camera, 3.6, 1)
	basse.Range, face.Range = 24, 20
	basse.Brightness, face.Brightness = 0.6, 0.45
	Sons.jouer("Souffle", 1.4, 0.75)
	noir.BackgroundTransparency = 0.1
	task.wait(0.45)
	noir.BackgroundTransparency = 0
	task.wait(0.12)
	assaut(noir, camera, 2.1, 0.5, false, true)
end
local derniere = nil

function Screamer.jouer(noir)
	Screamer.actif = true
	local camera = workspace.CurrentCamera
	local ambiante, champ = Lighting.Ambient, camera.FieldOfView
	-- Quoi qu'il arrive, l'écran et la caméra sont rendus au joueur à la fin
	local ok, erreur = pcall(function()
		if not modele then
			preparer()
		end
		Sons.silence()
		noir.BackgroundTransparency = 0
		Sons.jouer("Chute", 1.8, 0.8)
		camera.CameraType = Enum.CameraType.Scriptable
		Lighting.Ambient = Color3.new(0, 0, 0)
		local choix = {}
		for nom in SCENES do
			if nom ~= derniere then
				table.insert(choix, nom)
			end
		end
		derniere = choix[math.random(#choix)]
		SCENES[derniere](noir, camera)
	end)
	if not ok then
		warn("[Blackout] Screamer interrompu :", erreur)
	end
	noir.BackgroundTransparency = 0
	Sons.silence()
	if Lighting.Ambient == Color3.new(0, 0, 0) then -- sinon la maison a changé d'éclairage entre-temps : on garde le nouveau
		Lighting.Ambient = ambiante
	end
	camera.FieldOfView = champ
	camera.CameraType = Enum.CameraType.Custom
	if corps then
		corps.CFrame = SCENE + Vector3.new(0, 0, 400)
	end
	task.wait(0.9)
	Screamer.actif = false
end

return Screamer
