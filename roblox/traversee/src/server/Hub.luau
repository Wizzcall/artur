-- Le lobby : une grande place enneigée, entourée de hauts murs de neige, de drapeaux et de sapins. Boutique, roue, armes exclusives et portail vers la partie.
local Chiffres = require(script.Parent:WaitForChild("Chiffres"))
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Inventions = require(Shared:WaitForChild("Inventions"))
local Decor = require(script.Parent:WaitForChild("Decor"))
local Roue = require(Shared:WaitForChild("Roue"))
local V, A, rgb, PI, M = Vector3.new, CFrame.Angles, Color3.fromRGB, math.pi, Enum.Material
local BOULE = Enum.PartType.Ball
local O = Config.Hub
local T = Decor.Couleurs
local OR, ENCRE, ACIER, ROUGE, BLEU, VERT = rgb(255, 200, 74), rgb(30, 33, 44), rgb(66, 72, 90), rgb(170, 38, 46), rgb(38, 84, 150), rgb(34, 104, 80)
local LEGER = { CanCollide = false, CastShadow = false }
local R = 82

local hub = Instance.new("Model")
hub.Name = "Hub"
local k = Decor.nouveau(hub, CFrame.new(O))
local piece = k.piece
local TITRE, GRAS = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.SemiBold), Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium)
-- Enseigne lisible de loin ; les textes se traduisent chez chaque joueur (Textes.lire)
local function enseigne(pos, lignes, largeur)
	local a = piece(V(0.2, 0.2, 0.2), CFrame.new(pos), ENCRE, nil, { Transparency = 1, CanCollide = false, Name = "Enseigne" })
	local b = Instance.new("BillboardGui")
	b.Size, b.MaxDistance, b.LightInfluence = UDim2.fromScale(largeur, #lignes * largeur * 0.17), 190, 0
	for i, l in lignes do
		local t = Instance.new("TextLabel")
		t.Name, t.BackgroundTransparency, t.TextScaled, t.FontFace = l[1], 1, true, TITRE
		t.Size, t.Position, t.TextColor3, t.Text = UDim2.fromScale(1, l[3] / #lignes), UDim2.fromScale(0, (i - 1) / #lignes), l[2], ""
		t:SetAttribute("Cle", l[1])
		t:SetAttribute("Valeur", l[4])
		local c = Instance.new("UIStroke")
		c.Color, c.Thickness, c.Transparency = rgb(12, 14, 19), 1.5, 0.35
		c.Parent = t
		t.Parent = b
	end
	b.Adornee = a
	b.Parent = a
end
-- Dalle ronde : on marche dessus et l'écran s'ouvre
local function dalle(nom, x, z, couleur, d)
	k.cyl(0.7, d + 2.4, CFrame.new(x, 0.35, z), T.pierre, M.Slate, LEGER)
	k.cyl(0.8, d, CFrame.new(x, 0.38, z), couleur, M.Neon)
	local p = k.cyl(0.9, d - 0.5, CFrame.new(x, 0.4, z), ENCRE, M.Metal, { CanCollide = false })
	p.Name = "Dalle" .. nom
	for q = 0, 1 do
		k.pointe(3 - q, 1.4, 0.2, CFrame.new(x, 0.9, z) * A(PI / 2, 0, 0) * CFrame.new(0, -1.6 + q * 1.8, 0), couleur:Lerp(T.neige, 0.5), M.Neon)
	end
end

------------------------------------------------ le sol, les murs de neige et leurs glaçons
k.cyl(6, R * 2 + 60, CFrame.new(0, -3, 0), T.neige, M.Snow)
for q = 0, 3 do
	piece(V(700, 2, 700), CFrame.new(350 * (q % 2 * 2 - 1), -1.4, 350 * (math.floor(q / 2) * 2 - 1)), T.neige, M.Snow, { CastShadow = false })
end
for i = 0, 23 do
	local cf = A(0, i * PI / 12, 0)
	local h = 21 + (i * 5) % 4 * 1.6
	local mur = cf * CFrame.new(0, 0, R + 4) * A(0.07, 0, 0)
	piece(V(23, h, 8), mur * CFrame.new(0, h / 2 - 1, 0), T.ombre, M.Snow)
	piece(V(23, 4, 9.4), mur * CFrame.new(0, 1, 0), T.glace:Lerp(T.ombre, 0.55), M.Glacier)
	for q = -1, 1, 2 do -- bourrelets de neige sur la crête
		k.masse(15, 6, 13, mur * CFrame.new(q * 5.6, h - 0.6, 0))
	end
	k.glacons(mur * CFrame.new(0, h - 1.6, -4.7), 22, 7, 5.6)
	k.masse(26, 6 + i % 3, 13, cf * CFrame.new(0, -0.4, R - 1))
	piece(V(23, 80, 1), cf * CFrame.new(0, 38, R - 1), T.neige, nil, { Transparency = 1, Name = "Limite" })
	k.drapeau(cf * CFrame.new(-6, h - 3, R + 6), 25 + i % 3 * 3, if i % 2 == 0 then rgb(124, 30, 38) else rgb(30, 48, 84))
	-- guirlande qui court en haut du mur
	local a = PI / 12 * i - PI / 24
	local r = R - 2.4
	k.guirlande(V(math.sin(a) * r, h - 6, math.cos(a) * r), V(math.sin(a + PI / 12) * r, 21 + ((i + 1) * 5) % 4 * 1.6 - 6, math.cos(a + PI / 12) * r), 5, 2)
	if i % 3 == 1 then
		k.lanterne(cf * CFrame.new(0, 0, R - 10), 15, i % 6 == 1)
	end
end
-- Sapins géants derrière les murs, montagnes au loin
for i = 0, 8 do
	local a = i * 2 * PI / 9 + 0.3
	k.sapin(math.sin(a) * (R + 36), -1, math.cos(a) * (R + 36), 66 + i * 13 % 26, 5, 5, i % 2 == 0)
end
for i = 0, 11 do
	local a = i * PI / 6 + 0.5
	k.pic(math.sin(a) * 430, -60, math.cos(a) * 430, 190 + i * 37 % 90, i * 1.3)
end
------------------------------------------------ le grand sapin, ses cadeaux, le feu de camp
k.sapin(-52, 0, -26, 58, 6, 7, true)
for i, c in { { -44, -13, 7, ROUGE, OR }, { -38, -20, 5.4, BLEU, T.neige }, { -37, -29, 6.4, VERT, OR }, { -42, -38, 5, rgb(206, 156, 62), ROUGE }, { -52, -11, 5, T.neige, ROUGE }, { -35, -25, 3.4, ROUGE, T.neige }, { -45, -9, 3.6, BLEU, OR } } do
	k.cadeau(CFrame.new(c[1], 0, c[2]) * A(0, i * 0.8, 0), c[3], c[4], c[5])
end
k.brasero(CFrame.new(48, 0, -34), 1.3)
for q = 0, 3 do
	local c = CFrame.new(48, 1, -34) * A(0, q * PI / 2 + 0.5, 0) * CFrame.new(0, 0, 9)
	k.cyl(9, 2.4, c * A(0, 0, PI / 2), T.bois, M.Wood)
	k.cyl(9.1, 1.7, c * A(0, 0, PI / 2), rgb(196, 152, 104), M.Wood, LEGER)
end
for i, c in { ACIER, rgb(206, 156, 62), BLEU } do -- coffres alignés
	local cf = CFrame.new(66 - i * 2, 0, -14 + i * 10 - 22 + 6) * A(0, PI / 2 + 0.2, 0)
	k.cyl(0.8, 11, cf * CFrame.new(0, 0.2, 0), T.pierre, M.Slate)
	k.coffre(cf * CFrame.new(0, 0.6, 0), c)
end
k.buches(CFrame.new(70, 0, 0))

------------------------------------------------ la boutique : l'armurerie du chalet
local b = CFrame.new(54, 0, 24) * A(0, math.atan2(54, 54), 0) -- tournée vers l'arrivée ; avant = -Z local
piece(V(34, 1.6, 22), b * CFrame.new(0, 0.8, 0), T.pierre, M.Cobblestone)
piece(V(32, 17, 1.4), b * CFrame.new(0, 9, 9), T.bois, M.WoodPlanks)
for s = -1, 1, 2 do
	piece(V(1.4, 17, 18), b * CFrame.new(s * 15.4, 9, 0), T.bois, M.WoodPlanks)
	piece(V(2, 18, 2), b * CFrame.new(s * 15.4, 9.4, -9), T.sombre, M.Wood)
	k.trait2(b, V(s * 15, 12, -9), V(s * 10, 17.6, -9), 1, T.sombre)
	local pan = b * CFrame.new(0, 28.6, 0) * A(0, 0, -s * 0.56) * CFrame.new(s * 10.4, 0, 0)
	piece(V(21, 1, 25), pan, T.sombre, M.WoodPlanks)
	piece(V(20, 2.2, 24), pan * CFrame.new(-s * 0.2, 1.4, 0), T.neige, M.Snow)
	piece(V(21, 1.8, 0.8), pan * CFrame.new(0, 0, -12.8), T.clair, M.Wood)
	k.masse(4.6, 3.6, 24.6, pan * CFrame.new(s * 9.2, 1.2, 0))
	k.lanterne(b * CFrame.new(s * 19.4, 0, -11), 12, s == 1)
end
k.masse(4, 3, 25, b * CFrame.new(0, 30.6, 0))
k.pointe(31, 9.8, 0.8, b * CFrame.new(0, 18, -8.6), T.clair, M.WoodPlanks)
k.trait2(b, V(-16.4, 18, -9.2), V(16.4, 18, -9.2), 1.4, T.sombre)
k.glacons(b * CFrame.new(0, 17.4, -9.6), 30, 10, 2.6)
for q = -1, 1, 2 do -- épées croisées sur le fronton
	Inventions.batir("Nocturne", CFrame.new(O) * b * CFrame.new(-q * 2.2, 19.6, -9.6 - q * 0.2) * A(0, 0, q * 0.8 * -1), 1.15).Parent = hub
end
piece(V(26, 3.8, 3.4), b * CFrame.new(0, 3.4, -7), T.sombre, M.WoodPlanks)
piece(V(27, 0.7, 4.2), b * CFrame.new(0, 5.6, -7), T.clair, M.Wood)
for i, id in { "Comete", "Glaciale", "Faucheuse", "Voltage" } do -- les armes au mur
	piece(V(6.4, 13, 0.5), b * CFrame.new(-11.4 + (i - 1) * 7.6, 10.4, 8), ENCRE, M.Wood)
	piece(V(6.8, 0.6, 1), b * CFrame.new(-11.4 + (i - 1) * 7.6, 16.8, 7.8), T.dore, M.Metal)
	Inventions.batir(id, CFrame.new(O) * b * CFrame.new(-11.4 + (i - 1) * 7.6, if id == "Faucheuse" then 8 else 7.4, 7.2), 1.45).Parent = hub
end
k.lumiere(piece(V(1, 1, 1), b * CFrame.new(0, 15, 0), T.chaud, nil, { Transparency = 1, CanCollide = false }), T.chaud, 26, 2)
k.tonneau(b * CFrame.new(-19, 0, -5))
k.tonneau(b * CFrame.new(-19.4, 0, -1))
k.caisse(b * CFrame.new(20, 0, -3) * A(0, 0.4, 0), 4.4)
enseigne(V(54, 38, 24), { { "Boutique", OR, 1 } }, 20)
dalle("Boutique", 37, 8, OR, 9)

------------------------------------------------ la roue, sur son estrade de pierre
local w = CFrame.new(-54, 0, 24) * A(0, math.atan2(-54, 54), 0)
for q, d in { 30, 26, 22 } do
	k.cyl(1, d, w * CFrame.new(0, q - 0.5, 0), if q == 2 then ACIER else ENCRE, M.Slate)
end
k.cyl(0.25, 26.2, w * CFrame.new(0, 1.5, 0), OR, M.Neon)
for s = -1, 1, 2 do
	k.trait2(w, V(s * 9.6, 3, 5), V(s * 1.4, 17, 2.6), 2, T.sombre)
	k.trait2(w, V(s * 9.6, 3, 1), V(s * 1.4, 17, 2.6), 2, T.sombre)
	k.masse(8, 2.4, 6, w * CFrame.new(s * 11, 3, 5))
end
local disque = Roue.batir(CFrame.new(O) * w * CFrame.new(0, 17, 0), 12)
disque.Name = "RoueLobby"
disque.Parent = hub
k.pointe(3.4, 4.4, 1.2, w * CFrame.new(0, 32, -1.5) * A(0, 0, PI), ROUGE, M.Metal)
piece(V(4.4, 1.8, 2), w * CFrame.new(0, 32.4, -1.5), T.dore, M.Metal)
enseigne(V(-54, 40, 24), { { "Roue", OR, 1 }, { "ChanceInfini", rgb(255, 255, 255), 0.7 } }, 22)
dalle("Roue", -37, 8, rgb(255, 90, 90), 9)

------------------------------------------------ les socles exclusifs, au centre
local function socle(id, x, z, couleur, t)
	for q, d in { 15, 12.4, 9.8 } do
		k.cyl(1.2, d * t, CFrame.new(x, q * 1.2 - 0.6, z), if q == 2 then ACIER else ENCRE, M.Slate)
	end
	k.cyl(0.2, 12.6 * t, CFrame.new(x, 1.9, z), couleur, M.Neon) -- un fil de lumière dans la pierre
	local halo = k.cyl(0.2, 8 * t, CFrame.new(x, 3.6, z), couleur, M.Neon, { Name = "Halo" })
	k.cyl(0.3, 7.6 * t, CFrame.new(x, 3.66, z), ENCRE, M.Metal, LEGER)
	for q = 0, 3 do -- éclats de glace et neige au pied, derrière pour ne pas cacher l'arme
		local g = CFrame.new(x, 0, z) * A(0, ({ -1.35, -0.55, 0.5, 1.3 })[q + 1], 0) * CFrame.new(0, 0, 7.6 * t)
		k.cristal(g * A(0.3, 0, 0.12 * (q % 3 - 1)), 3.4 + q % 3 * 1.3, T.glace)
		k.masse(6, 1.8, 4, g)
	end
	local m = Inventions.batir(id, CFrame.new(O) * CFrame.new(x, 3.9 + 5.2 * t, z), 2.35 * t)
	m.PrimaryPart = m:FindFirstChild("Handle")
	m.Name = "Vedette" .. id
	m.Parent = hub
	k.lumiere(halo, couleur, 18, 2)
end
local exclusifs = Config.Rayons[#Config.Rayons].articles
for i, x in { 21, 0, -21 } do
	local a = exclusifs[i]
	local z = if i == 2 then 22 else 16
	socle(a.id, x, z, a.couleur, if i == 2 then 1.15 else 1)
	enseigne(V(x, if i == 2 then 30 else 26, z), { { a.id, rgb(255, 255, 255), 1 }, { "PrixRobux", OR, 0.8, a.robux } }, 12)
end
enseigne(V(0, 39, 20), { { "Exclusifs", OR, 1 }, { "Limite", rgb(255, 255, 255), 0.55 } }, 25)
dalle("Exclusifs", 0, 5, rgb(120, 210, 255), 8)
socle("Infini", -66, 0, rgb(255, 140, 240), 0.9)
enseigne(V(-66, 25, 0), { { "Infini", rgb(255, 255, 255), 1 }, { "ChanceInfini", rgb(255, 190, 246), 0.8 } }, 12)

------------------------------------------------ la porte des glaces, au fond : l'entrée de la partie
local f = CFrame.new(0, 0, 62)
for q, t in { 42, 36, 30 } do
	piece(V(t, 1, 18 - q * 2), f * CFrame.new(0, q - 0.5, 0), if q == 2 then ACIER else ENCRE, M.Slate)
end
for s = -1, 1, 2 do
	for q = 0, 4 do
		local bloc = f * CFrame.new(s * (13 - q * 0.4), 5.4 + q * 5, 0) * A(0, q * 0.16 * s, s * 0.03)
		piece(V(6.4 - q * 0.3, 5.2, 6.4 - q * 0.3), bloc, T.roche:Lerp(T.pierre, q % 2 * 0.6), M.Slate)
		piece(V(0.3, 3.4, 0.3), bloc * CFrame.new(-s * 1.6, 0, -3.1), rgb(150, 214, 255), M.Neon)
	end
	k.masse(10, 3, 9, f * CFrame.new(s * 13, 3, 0))
	k.cristal(f * CFrame.new(s * 17, 0, -2) * A(0, 0, -s * 0.24), 17, T.glace)
	k.cristal(f * CFrame.new(s * 20, 0, -4) * A(0, 0.5, -s * 0.4), 11, T.glace)
	k.cristal(f * CFrame.new(s * 7, 32, 0) * A(0, 0, -s * 0.3), 7, T.glace)
	k.brasero(f * CFrame.new(s * 19.5, 0, -16), 1.1)
end
piece(V(32, 5, 7), f * CFrame.new(0, 31, 0), T.roche, M.Slate)
k.masse(34, 4, 8.4, f * CFrame.new(0, 33.6, 0))
k.glacons(f * CFrame.new(0, 28.6, -3.4), 30, 11, 4.4)
-- Le voile : bleu profond, éclairci vers le cœur, avec de fins rideaux de lumière
piece(V(21, 26, 0.6), f * CFrame.new(0, 15.8, 0.5), rgb(16, 40, 92), M.Neon, { Transparency = 0.08, Name = "Voile" })
for q = 1, 4 do
	piece(V(21 - q * 4.4, 26 - q * 1.6, 0.1), f * CFrame.new(0, 15.8 - q * 0.8, 0.2 - q * 0.14), rgb(70, 150, 240):Lerp(rgb(190, 232, 255), q / 4), M.Neon, { Transparency = 0.8 })
end
for i = 0, 15 do
	local h = k.hasard(8, 23)
	piece(V(0.1 + i % 3 * 0.08, h, 0.1), f * CFrame.new(-9.4 + i * 1.25, 3.4 + h / 2, -0.6), rgb(176, 224, 255), M.Neon, { Transparency = 0.35 + i % 4 * 0.12 })
end
enseigne(V(0, 48, 62), { { "Jouer", rgb(190, 240, 255), 1 }, { "EtatPartie", rgb(255, 255, 255), 0.6 } }, 24)
dalle("Jouer", 0, 47, rgb(100, 200, 255), 10)
Chiffres.ecrire(hub, CFrame.new(O) * CFrame.new(0, 29.1, 58.2), Chiffres.annee, 0.76, T.dore, M.Metal) -- l'année, gravée au fronton
for s = -1, 1, 2 do -- deux tours de garde derrière la porte
	k.tour(CFrame.new(s * 34, 0, R + 24), 19, 46, true)
end
piece(V(60, 34, 8), CFrame.new(0, 17, R + 24), T.pierre, M.Brick)
for q = 0, 7 do
	piece(V(4.6, 4.4, 8.4), CFrame.new(-26.6 + q * 7.6, 36, R + 24), T.pierre, M.Brick)
	k.masse(5.4, 2, 9, CFrame.new(-26.6 + q * 7.6, 38.4, R + 24))
end

------------------------------------------------ l'allée de dalles, de l'arrivée jusqu'à la porte
for i = 0, 13 do
	for q = -1, 1 do
		local ton = k.hasard(0, 0.5)
		piece(V(5.6 + k.hasard(-0.5, 0.3), 0.5, 5.7), CFrame.new(q * 6.1 + (i % 2 - 0.5) * 1.6, 0.06 + k.hasard(0, 0.08), -42 + i * 6.2) * A(0, k.hasard(-0.04, 0.04), 0), T.pierre:Lerp(T.roche, ton), M.Slate, { CastShadow = false })
	end
	for s = -1, 1, 2 do
		k.masse(4 + k.hasard(0, 3), 1.1, 6.6, CFrame.new(s * (11 + k.hasard(0, 1)), 0, -42 + i * 6.2))
	end
end
for i = 0, 1 do
	for s = -1, 1, 2 do
		k.lanterne(CFrame.new(s * 20, 0, -22 + i * 20) * A(0, s * PI / 2, 0), 11, i == 1)
	end
end
------------------------------------------------ les tableaux de classement
local METAUX = { rgb(255, 204, 82), rgb(208, 216, 232), rgb(222, 146, 92) }
local function tableau(cle, x, z, couleur)
	local cf = CFrame.lookAt(V(x, 0, z), V(0, 0, -36))
	for s = -1, 1, 2 do
		piece(V(1.8, 34, 1.8), cf * CFrame.new(s * 12.4, 17, 0.6), T.sombre, M.Wood)
		k.masse(8, 3, 6, cf * CFrame.new(s * 12, 0, 0))
		k.masse(2.6, 1.4, 2.6, cf * CFrame.new(s * 12.4, 34, 0.6))
		k.trait2(cf, V(s * 12.4, 1, 6), V(s * 12.4, 16, 1.4), 1.2, T.sombre)
	end
	piece(V(25, 30, 1), cf * CFrame.new(0, 18, 0.8), T.bois, M.WoodPlanks)
	piece(V(26.6, 1.6, 2.4), cf * CFrame.new(0, 33.2, 0.6), T.sombre, M.Wood)
	piece(V(26.6, 1.4, 2.2), cf * CFrame.new(0, 3, 0.6), T.sombre, M.Wood)
	k.masse(27, 2.4, 3.6, cf * CFrame.new(0, 34.2, 0.6))
	k.glacons(cf * CFrame.new(0, 2.4, -0.2), 25, 9, 2.4)
	local ecran = piece(V(22.4, 28, 0.4), cf * CFrame.new(0, 18, 0), rgb(18, 20, 28), nil, { Name = "Tableau" .. cle })
	local g = Instance.new("SurfaceGui")
	g.Name, g.Face, g.CanvasSize, g.LightInfluence, g.MaxDistance = "Ecran", Enum.NormalId.Front, Vector2.new(560, 700), 0, 220
	local function cadre(nom, y, h, c)
		local o = Instance.new("Frame")
		o.Name, o.Position, o.Size, o.BackgroundColor3, o.BorderSizePixel = nom, UDim2.fromOffset(12, y), UDim2.fromOffset(536, h), c, 0
		local u = Instance.new("UICorner")
		u.CornerRadius = UDim.new(0, 4)
		u.Parent = o
		o.Parent = g
		return o
	end
	local function mot(parent, nom, px, l, h, taille, c, cote, valeur)
		local t = Instance.new("TextLabel")
		t.Name, t.BackgroundTransparency, t.FontFace, t.TextSize, t.TextColor3, t.Text = nom, 1, if nom == "Nom" then GRAS else TITRE, taille, c, valeur
		t.Position, t.Size, t.TextXAlignment, t.TextTruncate = UDim2.fromOffset(px, 0), UDim2.fromOffset(l, h), cote, Enum.TextTruncate.AtEnd
		t.Parent = parent
		return t
	end
	local G, D, C = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
	local BLANC = rgb(255, 255, 255)
	cadre("Filet", 74, 3, couleur)
	mot(cadre("Tete", 10, 62, rgb(18, 20, 28)), "Titre", 8, 520, 62, 44, BLANC, G, ""):SetAttribute("Cle", "Tableau" .. cle)
	for i = 1, 10 do
		local l = cadre("Ligne" .. i, 86 + (i - 1) * 53, 48, rgb(29, 33, 42))
		mot(l, "Rang", 6, 44, 48, 30, METAUX[i] or rgb(168, 176, 196), C, tostring(i))
		local p = Instance.new("ImageLabel")
		p.Name, p.Position, p.Size, p.BackgroundColor3, p.BorderSizePixel, p.Image = "Photo", UDim2.fromOffset(54, 4), UDim2.fromOffset(40, 40), rgb(66, 72, 92), 0, ""
		local u = Instance.new("UICorner")
		u.CornerRadius = UDim.new(0, 4)
		u.Parent = p
		p.Parent = l
		mot(l, "Nom", 106, 268, 48, 23, BLANC, G, "—")
		mot(l, "Valeur", 376, 146, 48, 29, METAUX[i] or rgb(214, 220, 234), D, "")
	end
	local moi = cadre("Toi", 624, 64, couleur:Lerp(rgb(18, 20, 28), 0.72))
	mot(moi, "Nom", 20, 300, 64, 26, BLANC, G, ""):SetAttribute("Cle", "Toi")
	mot(moi, "Valeur", 320, 196, 64, 34, BLANC, D, "0"):SetAttribute("Score", cle)
	g.Parent = ecran
end
tableau("Temps", 37, 57, rgb(40, 110, 200))
tableau("Victoires", -37, 57, rgb(196, 138, 30))
tableau("Prises", 60, -46, rgb(186, 42, 52))

------------------------------------------------ arrivée
local depart = Instance.new("SpawnLocation")
depart.Anchored, depart.Neutral, depart.Size, depart.Transparency, depart.Duration, depart.CanCollide = true, true, V(24, 0.2, 14), 1, 0, false
depart.CFrame = CFrame.new(O) * CFrame.new(0, 0.3, -36) * A(0, PI, 0)
depart.Parent = hub
hub.Parent = workspace
return hub
