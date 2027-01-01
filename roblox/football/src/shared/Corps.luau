-- Les corps des footballeurs : modèles 3D soudés sur le squelette R15, tenues et mannequins de présentation.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Modele = require(Shared:WaitForChild("Modele"))
local Images = require(Shared:WaitForChild("Images"))
local J, V, CF = Modele.joints, Vector3.new, CFrame.new
local Corps = {}
Corps.Tetes = 5

-- Matière de chaque morceau
local function matiere(nom)
	if string.find(nom, "^Tete") then
		return "Tete"
	elseif string.find(nom, "^Cheveux") then
		return "Cheveux"
	elseif string.find(nom, "^Crampon") then
		return "Crampon"
	elseif nom == "Numero" then
		return "Numero"
	elseif string.find(nom, "^Bras") or string.find(nom, "^Avant") or string.find(nom, "^Cuisse") or string.find(nom, "^Mollet") or string.find(nom, "^Tibia") or nom == "Nuque" then
		return "Peau"
	end
	return "Kit"
end
local TEINTS = { [0] = Color3.fromRGB(222, 176, 148), Color3.fromRGB(92, 60, 44), Color3.fromRGB(226, 184, 148), Color3.fromRGB(150, 102, 74), Color3.fromRGB(236, 196, 174) }
local COIFFES = { [0] = Color3.fromRGB(48, 32, 24), Color3.fromRGB(20, 17, 16), Color3.fromRGB(18, 17, 19), Color3.fromRGB(22, 18, 17), Color3.fromRGB(158, 98, 52) }

-- Maillot rentré ou sorti, chaussettes basses, moyennes ou hautes : quelle pièce porter ; `pieces` : les modèles chargés
local function porte(nom, t, pieces)
	local rentre = t.maillot == "Rentre" and pieces:FindFirstChild("MaillotRentre") ~= nil
	if nom == "Maillot" then
		return not rentre
	elseif nom == "MaillotRentre" then
		return rentre
	end
	local genre = string.match(nom, "^Chaussette(%a-)Left$") or string.match(nom, "^Chaussette(%a-)Right$")
	local tibia = string.find(nom, "^Tibia") ~= nil
	if genre or tibia then
		local voulu = if not pieces:FindFirstChild("TibiaLeft") then "" elseif t.chaussettes == "Basses" then "Basse" elseif t.chaussettes == "Moyennes" then "Mi" else ""
		return if tibia then voulu ~= "" else genre == voulu
	end
	return true
end
-- La corpulence : tout le corps est agrandi en hauteur et en largeur, la tête seulement en hauteur
local function gabarit(t)
	local h = t.haut or 1
	local l = h * (t.large or 1)
	return h, V(l, h, l)
end

------------------------------------------------ serveur : charge les modèles et les remet à la bonne échelle
-- L'import peut changer l'échelle ou tourner l'ensemble : quatre petits repères donnent la transformation exacte.
local function importer(id, plus, dossier)
	local ok, asset = pcall(function()
		return game:GetService("InsertService"):LoadAsset(tonumber(id))
	end)
	if not ok or not asset then
		warn("[Football] Corps 3D indisponibles :", asset)
		return false
	end
	local l = {}
	for _, o in asset:GetDescendants() do
		if o:IsA("MeshPart") then
			l[o.Name] = o
		end
	end
	local base, k = CFrame.identity, nil
	local o, x, y, z = l.RepereO, l.RepereX, l.RepereY, l.RepereZ
	if o and x and y and z then
		local ex, ey, ez = x.CFrame.Position - o.CFrame.Position, y.CFrame.Position - o.CFrame.Position, z.CFrame.Position - o.CFrame.Position
		if ex.Magnitude > 0.001 and ex.Unit:Cross(ey.Unit):Dot(ez.Unit) > 0.98 then
			base, k = CFrame.fromMatrix(Vector3.zero, ex.Unit, ey.Unit, ez.Unit), ex.Magnitude / 12
		end
	end
	local manque, faux = {}, 0
	for nom, m in Modele.pieces do
		if m.r == "" or (m.plus == true) ~= plus then
			continue
		end
		local s = l[nom]
		if not s then
			table.insert(manque, nom)
			continue
		end
		local rot = base:Inverse() * s.CFrame.Rotation
		local e = k or s.Size.Y / m.t.Y
		local t = s.Size / e
		local r, u, a = rot.RightVector * t.X, rot.UpVector * t.Y, rot.LookVector * t.Z
		local vu = V(math.abs(r.X) + math.abs(u.X) + math.abs(a.X), math.abs(r.Y) + math.abs(u.Y) + math.abs(a.Y), math.abs(r.Z) + math.abs(u.Z) + math.abs(a.Z))
		if (vu - m.t).Magnitude > 0.12 then
			faux += 1
		end
		local p = s:Clone()
		p:ClearAllChildren()
		local function etirer(axe) -- la silhouette finale, mesurée dans le repère de la pièce
			return math.abs(axe.X) * m.e.X + math.abs(axe.Y) * m.e.Y + math.abs(axe.Z) * m.e.Z
		end
		t *= V(etirer(rot.RightVector), etirer(rot.UpVector), etirer(rot.LookVector))
		p.Name, p.Size, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = nom, t, false, false, false, false, true
		p.Material, p.Color, p.TextureID = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1), ""
		p.CastShadow = m.t.Y > 0.5
		p.CFrame = CF(m.f) * rot
		p.Parent = dossier
	end
	asset:Destroy()
	if #manque > 0 or faux > 2 then
		warn("[Football] Corps 3D incomplets :", table.concat(manque, " "), "tailles inattendues :", faux)
		return false
	end
	return true
end
function Corps.installer()
	local dossier = Instance.new("Folder")
	dossier.Name = "Corps"
	if not importer(Images.Joueurs, false, dossier) then
		return false
	end
	importer(Images.Tenues, true, dossier) -- raté : tout le monde garde la tenue de base
	dossier.Parent = RS
	return true
end
function Corps.pret()
	return RS:FindFirstChild("Corps") ~= nil
end

------------------------------------------------ squelette
local function milieu(a, b)
	return (J[a] + J[b]) / 2
end
local C = {
	HumanoidRootPart = J.Root, LowerTorso = J.Root + V(0, 0.1, 0), UpperTorso = J.Waist + V(0, 0.75, -0.12), Head = J.Neck + V(0, 0.31, -0.13),
}
for _, c in { "Left", "Right" } do
	C[c .. "UpperArm"], C[c .. "LowerArm"], C[c .. "Hand"] = milieu(c .. "Shoulder", c .. "Elbow"), milieu(c .. "Elbow", c .. "Wrist"), J[c .. "Wrist"] - V(0, 0.2, 0)
	C[c .. "UpperLeg"], C[c .. "LowerLeg"], C[c .. "Foot"] = milieu(c .. "Hip", c .. "Knee"), milieu(c .. "Knee", c .. "Ankle"), J[c .. "Ankle"] + V(0, -0.1, -0.2)
end
-- L'épaule pivote dans la manche, pas au-dessus : sinon, bras levés, les manches se détachent du maillot.
-- (fait après les centres : les pièces ne bougent pas, seul l'axe change)
J = table.clone(J)
J.LeftShoulder, J.RightShoulder = V(-0.68, 4.78, J.LeftShoulder.Z), V(0.68, 4.78, J.RightShoulder.Z)
local LIENS = { Root = { "HumanoidRootPart", "LowerTorso" }, Waist = { "LowerTorso", "UpperTorso" }, Neck = { "UpperTorso", "Head" } }
for _, c in { "Left", "Right" } do
	LIENS[c .. "Shoulder"], LIENS[c .. "Elbow"], LIENS[c .. "Wrist"] = { "UpperTorso", c .. "UpperArm" }, { c .. "UpperArm", c .. "LowerArm" }, { c .. "LowerArm", c .. "Hand" }
	LIENS[c .. "Hip"], LIENS[c .. "Knee"], LIENS[c .. "Ankle"] = { "LowerTorso", c .. "UpperLeg" }, { c .. "UpperLeg", c .. "LowerLeg" }, { c .. "LowerLeg", c .. "Foot" }
end
local function apparence(p, genre, id)
	local a = RS:FindFirstChild("Apparences")
	a = a and a:FindFirstChild(genre)
	a = a and a:FindFirstChild(id)
	local avant = p:FindFirstChildOfClass("SurfaceAppearance")
	if avant and avant.Name == id then
		return
	end
	if avant then
		avant:Destroy()
	end
	if a then
		a:Clone().Parent = p
	end
end
local function sous(perso, h, haut, ech)
	h.AutomaticScalingEnabled = false
	local animer = perso:FindFirstChild("Animate")
	if animer then
		animer:Destroy()
	end
	for _, o in perso:GetChildren() do
		if o:IsA("Accessory") or o:IsA("Clothing") or o:IsA("ShirtGraphic") or o:IsA("CharacterMesh") then
			o:Destroy()
		end
	end
	for nom in C do
		local p = perso:FindFirstChild(nom)
		if p then
			p.Transparency = 1
			for _, d in p:GetChildren() do
				if d:IsA("Decal") or d:IsA("SurfaceAppearance") then
					d:Destroy()
				end
			end
		end
	end
	for nom, x in LIENS do
		local a, b = perso:FindFirstChild(x[1]), perso:FindFirstChild(x[2])
		if a and b then
			local c0, c1 = CF((J[nom] - C[x[1]]) * ech), CF((J[nom] - C[x[2]]) * (if nom == "Neck" then V(haut, haut, haut) else ech))
			for i, p in { a, b } do
				local att = p:FindFirstChild(nom .. "RigAttachment")
				if att then
					att.CFrame = if i == 1 then c0 else c1
				end
			end
			local j = b:FindFirstChild(nom)
			if j and j:IsA("Motor6D") then
				j.C0, j.C1 = c0, c1
				j:SetAttribute("Repos", c0)
			elseif j and j:IsA("AnimationConstraint") then
				j.Attachment0.CFrame, j.Attachment1.CFrame = c0, c1
				j:SetAttribute("Repos", c0)
			end
		end
	end
	local r = perso.HumanoidRootPart
	h.HipHeight = C.HumanoidRootPart.Y * haut - r.Size.Y / 2
	perso:SetAttribute("Taille", haut)
end
-- Une pièce à la bonne corpulence ; `m` : ses mesures
local function grandir(p, m, haut, ech)
	local k = if m.r == "Head" then V(haut, haut, haut) else ech
	local rot = p.CFrame.Rotation
	local function etirer(axe)
		return math.abs(axe.X) * k.X + math.abs(axe.Y) * k.Y + math.abs(axe.Z) * k.Z
	end
	p.Size *= V(etirer(rot.RightVector), etirer(rot.UpVector), etirer(rot.LookVector))
	return k
end
-- Où va une pièce quand le corps grandit : la tête suit le cou
local function place(p, m, haut, ech)
	return if m.r == "Head" then J.Neck * ech + (p - J.Neck) * haut else p * ech
end
-- tenue = { kit, tete, crampon, numero, encre, haut, large, maillot, chaussettes }
function Corps.vetir(perso, t)
	local pieces = RS:FindFirstChild("Corps")
	local h = perso:FindFirstChildOfClass("Humanoid")
	if not pieces or not h or not perso:FindFirstChild("UpperTorso") then
		return false
	end
	local d = perso:FindFirstChild("Tenue")
	local haut, ech = gabarit(t)
	local forme = table.concat({ t.tete, haut, ech.X, t.maillot or "", t.chaussettes or "" }, " ")
	if d and d:GetAttribute("Forme") ~= forme then
		d:Destroy()
		d = nil
	end
	if not d then
		sous(perso, h, haut, ech)
		d = Instance.new("Folder")
		d.Name = "Tenue"
		d:SetAttribute("Tete", t.tete)
		d:SetAttribute("Forme", forme)
		for _, s in pieces:GetChildren() do
			local genre, m = matiere(s.Name), Modele.pieces[s.Name]
			if (genre == "Tete" or genre == "Cheveux") and string.sub(s.Name, -1) ~= tostring(t.tete) or not porte(s.Name, t, pieces) then
				continue
			end
			local os = perso:FindFirstChild(m.r)
			if os then
				local p = s:Clone()
				local w = Instance.new("Weld")
				local k = grandir(p, m, haut, ech)
				w.Name, w.Part0, w.Part1, w.C0, w.Parent = "Soudure", os, p, CF((s.CFrame.Position - C[m.r]) * k) * s.CFrame.Rotation, p
				p.CFrame = os.CFrame * w.C0
				p.Parent = d
			end
		end
		d.Parent = perso
	end
	for _, p in d:GetChildren() do
		local genre = matiere(p.Name)
		if genre == "Kit" then
			apparence(p, "Kit", t.kit)
		elseif genre == "Crampon" then
			apparence(p, "Crampon", t.crampon)
		elseif genre == "Numero" then
			if t.numero then
				apparence(p, "Numero", t.numero .. t.encre)
			else
				p:Destroy() -- l'arbitre n'en porte pas
			end
		else
			apparence(p, genre, genre .. t.tete)
			p.Color = if genre == "Cheveux" then COIFFES[t.tete] else TEINTS[t.tete]
		end
	end
	return true
end

------------------------------------------------ téléphone : mannequins dans les menus
local function couleurDe(genre, t)
	if genre == "Kit" then
		return Images.Kits[t.kit]
	elseif genre == "Crampon" then
		return Images.Crampons[t.crampon]
	end
	return Images[genre] and Images[genre][t.tete + 1]
end
local function image(p, genre, t)
	local id = couleurDe(genre, t)
	if id then
		p.TextureID = "rbxassetid://" .. id
	end
	if genre == "Cheveux" then
		p.Color = COIFFES[t.tete]
	elseif genre == "Peau" or genre == "Tete" then
		p.Color = TEINTS[t.tete]
	end
end
function Corps.mannequin(t)
	local pieces = RS:FindFirstChild("Corps")
	if not pieces then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = "Mannequin"
	local haut, ech = gabarit(t)
	m:SetAttribute("Haut", haut)
	m:SetAttribute("Ech", ech)
	for _, s in pieces:GetChildren() do
		local genre = matiere(s.Name)
		if genre == "Numero" or ((genre == "Tete" or genre == "Cheveux") and string.sub(s.Name, -1) ~= tostring(t.tete)) or not porte(s.Name, t, pieces) then
			continue
		end
		local p = s:Clone()
		p.Anchored = true
		p.CFrame = CF(place(s.CFrame.Position, Modele.pieces[s.Name], haut, ech)) * s.CFrame.Rotation
		grandir(p, Modele.pieces[s.Name], haut, ech)
		image(p, genre, t)
		p.Parent = m
	end
	return m
end
-- Met un mannequin dans une pose de Gestes.pose : on suit les os depuis le bassin
local ORDRE = { "Root", "Waist", "Neck", "LeftShoulder", "LeftElbow", "LeftWrist", "RightShoulder", "RightElbow", "RightWrist", "LeftHip", "LeftKnee", "LeftAnkle", "RightHip", "RightKnee", "RightAnkle" }
local RAD = math.pi / 180
function Corps.poser(m, pose, base)
	local os = { HumanoidRootPart = base or CFrame.identity }
	local haut, ech = m:GetAttribute("Haut") or 1, m:GetAttribute("Ech") or V(1, 1, 1)
	for _, nom in ORDRE do
		local a, l = pose and pose[nom], LIENS[nom]
		local c = os[l[1]] * CF(J[nom] * ech + (if nom == "Root" and pose then V(0, (pose.haut or 0) * haut, 0) else Vector3.zero))
		os[l[2]] = (if a then c * CFrame.Angles(a[1] * RAD, a[2] * RAD, a[3] * RAD) else c) * CF(-J[nom] * ech)
	end
	local pieces = RS:FindFirstChild("Corps")
	for _, p in m:GetChildren() do
		local s, d = pieces:FindFirstChild(p.Name), Modele.pieces[p.Name]
		if s and d then
			p.CFrame = os[d.r] * CF(place(s.CFrame.Position, d, haut, ech)) * s.CFrame.Rotation
		end
	end
end
function Corps.rhabiller(m, t)
	for _, p in m:GetChildren() do
		image(p, matiere(p.Name), t)
	end
end
-- Tenue d'avant-match : maillot d'échauffement, ou veste à manches longues quand il pleut
local SOMBRE = Color3.fromRGB(26, 29, 38)
local function avantMatch(p, tete, couleur, veste)
	local genre = matiere(p.Name)
	if genre == "Kit" then
		local haut = string.find(p.Name, "^Maillot") ~= nil or string.find(p.Name, "^Manche") ~= nil
		p.TextureID, p.Color = "rbxassetid://" .. (if veste then Images.Veste else Images.Echauf), if haut then couleur else SOMBRE
	elseif veste and genre == "Peau" and (string.find(p.Name, "^Bras") or string.find(p.Name, "^Avant")) then
		p.TextureID, p.Color = "rbxassetid://" .. Images.Manches[tete + 1], couleur
	end
end
function Corps.echauffer(m, t, couleur, veste)
	Corps.rhabiller(m, t)
	for _, p in m:GetChildren() do
		avantMatch(p, t.tete, couleur, veste)
	end
end
-- Un vrai joueur enfile (ou retire) sa veste, sur ce téléphone seulement
local vestes = {}
function Corps.veste(perso, couleur)
	for d in vestes do
		if not d.Parent then
			vestes[d] = nil
		end
	end
	local d = perso:FindFirstChild("Tenue")
	if couleur and d and not vestes[d] then
		local l = {}
		vestes[d] = l
		for _, p in d:GetChildren() do
			local genre = matiere(p.Name)
			if genre == "Numero" then
				l[p] = { t = p.Transparency }
				p.Transparency = 1
			elseif genre == "Kit" or genre == "Peau" then
				local a = p:FindFirstChildOfClass("SurfaceAppearance")
				local avant, teinte = p.TextureID, p.Color
				avantMatch(p, d:GetAttribute("Tete") or 0, couleur, true)
				if p.TextureID ~= avant then
					l[p] = { a = a, i = avant, c = teinte }
					if a then
						a.Parent = nil
					end
				end
			end
		end
	elseif not couleur and d and vestes[d] then
		for p, x in vestes[d] do
			if p.Parent then
				if x.t then
					p.Transparency = x.t
				else
					p.TextureID, p.Color = x.i, x.c
					if x.a and not p:FindFirstChildOfClass("SurfaceAppearance") then
						x.a.Parent = p
					end
				end
			end
		end
		vestes[d] = nil
	end
end
function Corps.chaussure(id)
	local s = RS:FindFirstChild("Corps") and RS.Corps:FindFirstChild("CramponRight")
	if not s then
		return nil
	end
	local p = s:Clone()
	p.Anchored = true
	image(p, "Crampon", { crampon = id })
	return p
end
return Corps
