-- Le lobby vu par le joueur : dalles qui ouvrent les écrans, armes qui tournent, enseignes traduites, mode spectateur.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Textes = require(Shared:WaitForChild("Textes"))
local moi = Players.LocalPlayer
local Lobby = { actions = {} }
local hub = workspace:WaitForChild("Hub")
local T = Textes.lire

local dalles, vedettes, etats = {}, {}, {}
for _, o in hub:GetChildren() do
	local nom = string.match(o.Name, "^Dalle(.+)")
	if nom then
		table.insert(dalles, { nom = nom, cf = o.CFrame, rayon = o.Size.Y / 2 })
	elseif string.find(o.Name, "^Vedette") then
		table.insert(vedettes, { modele = o, cf = o.PrimaryPart.CFrame })
	end
end
local roue = hub:WaitForChild("RoueLobby")
local cfRoue = roue.PrimaryPart.CFrame
for _, t in hub:GetDescendants() do
	local cle = t:IsA("TextLabel") and t:GetAttribute("Cle")
	if cle == "EtatPartie" then
		table.insert(etats, t)
	elseif cle then
		t.Text = T(cle, t:GetAttribute("Valeur"))
	end
end

-- Mes propres scores, en bas de chaque tableau
local scores = {}
for _, t in hub:GetDescendants() do
	if t:IsA("TextLabel") and t:GetAttribute("Score") then
		table.insert(scores, t)
	end
end
function Lobby.scores()
	for _, t in scores do
		local cle = t:GetAttribute("Score")
		local v = moi:GetAttribute(cle) or 0
		t.Text = if cle == "Temps" then Textes.duree(v) else tostring(v)
	end
end
function Lobby.dedans(position)
	return (position - Config.Hub).Magnitude < 160
end
-- Une dalle agit une fois quand on y entre
local sur, dernierTour = nil, 0
function Lobby.image(position, t)
	if not Lobby.dedans(position) then
		sur = nil
		return
	end
	local ici = nil
	for _, d in dalles do
		local e = position - d.cf.Position
		if Vector3.new(e.X, 0, e.Z).Magnitude < d.rayon and math.abs(e.Y) < 9 then
			ici = d.nom
		end
	end
	if ici ~= sur then
		sur = ici
		if ici and Lobby.actions[ici] then
			Lobby.actions[ici]()
		end
	end
	if t - dernierTour > 0.05 then -- vingt fois par seconde suffisent
		dernierTour = t
		for i, v in vedettes do
			v.modele:PivotTo(CFrame.new(v.cf.Position + Vector3.new(0, math.sin(t * 1.4 + i) * 0.5, 0)) * CFrame.Angles(0, t * 0.7 + i, 0) * v.cf.Rotation)
		end
		roue:PivotTo(cfRoue * CFrame.Angles(t * 0.25, 0, 0))
		local enCours = (workspace:GetAttribute("Traversee") or 0) > 0
		local reste = math.max(0, math.ceil((workspace:GetAttribute("Fin") or 0) - workspace:GetServerTimeNow()))
		for _, e in etats do
			e.Text = if enCours then T("EnCours") else T("Prochaine", reste)
		end
	end
end

------------------------------------------------ regarder la partie depuis le lobby
local vu
local function candidats()
	local l = {}
	for _, m in workspace:GetChildren() do
		local r = m:IsA("Model") and m ~= moi.Character and m:FindFirstChildOfClass("Humanoid") and m:FindFirstChild("HumanoidRootPart")
		if r and not Lobby.dedans(r.Position) then
			table.insert(l, m)
		end
	end
	return l
end
-- Passe au coureur suivant ; renvoie son nom, ou nil si on revient à soi
function Lobby.regarder(suivant)
	local l = if suivant then candidats() else {}
	local i = if vu then table.find(l, vu) or 0 else 0
	vu = l[i + 1]
	local cible = vu or moi.Character
	local h = cible and cible:FindFirstChildOfClass("Humanoid")
	if h then
		workspace.CurrentCamera.CameraSubject = h
	end
	return vu and vu.Name
end
function Lobby.spectateur()
	if vu and not vu.Parent then
		Lobby.regarder(false)
	end
	return vu and vu.Name
end
-- Quelqu'un danse en musique tout près
function Lobby.musiqueProche(pos)
	for _, j in game:GetService("Players"):GetPlayers() do
		local r = j.Character and j.Character:FindFirstChild("HumanoidRootPart")
		if r and r:FindFirstChild("MusiqueDanse") and (r.Position - pos).Magnitude < 60 then
			return true
		end
	end
	return false
end
return Lobby
