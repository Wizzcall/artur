-- Chaque arme a son propre son, entendu à l'endroit du coup. Tous sont dans un seul fichier, un toutes les deux secondes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local creer = require(script.Parent:WaitForChild("Style")).creer
local SonsArmes = { joues = 0 }
local ORDRE = { "Nocturne", "Voltage", "Comete", "Glaciale", "Faucheuse", "Eclipse", "Abysse", "Solaris", "Ronce", "Infini", "Impact", "Piece", "Fragment", "Portail" }
local DUREE = 1.9
-- Gardé prêt dès l'arrivée : le premier coup sonne sans attendre le chargement
local modele = creer("Sound", { Name = "Armes", SoundId = "rbxassetid://" .. Config.Sons.Armes, PlaybackRegionsEnabled = true, RollOffMode = Enum.RollOffMode.InverseTapered, RollOffMinDistance = 16, RollOffMaxDistance = 130 }, SoundService)

local function lire(nom, volume, vitesse, pos)
	local i = table.find(ORDRE, nom)
	if not i then
		return
	end
	SonsArmes.joues += 1
	local debut = 0.1 + (i - 1) * 2
	local s = modele:Clone()
	s.Name, s.Volume, s.PlaybackSpeed, s.PlaybackRegion = nom, volume, vitesse, NumberRange.new(debut, debut + DUREE)
	local point = pos and creer("Part", { Name = "Son", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(pos) }, workspace)
	s.Parent = point or SoundService
	s.TimePosition = debut
	s:Play()
	task.delay(DUREE / vitesse + 0.1, function()
		(point or s):Destroy()
	end)
	return s
end
function SonsArmes.frapper(nom, pos)
	return lire(nom, 1, 0.96 + math.random() * 0.08, pos)
end
function SonsArmes.impact()
	return lire("Impact", 0.8, 0.95 + math.random() * 0.1)
end
function SonsArmes.ramasser(nom, hauteur)
	return lire(nom, 0.7, if hauteur then hauteur elseif nom == "Piece" then 0.97 + math.random() * 0.1 else 1)
end
-- Dans la boutique : on entend l'arme qu'on regarde
local apercu
function SonsArmes.essayer(nom)
	if apercu and apercu.Parent then
		apercu:Stop()
	end
	apercu = lire(nom, 0.55, 1)
end
return SonsArmes
