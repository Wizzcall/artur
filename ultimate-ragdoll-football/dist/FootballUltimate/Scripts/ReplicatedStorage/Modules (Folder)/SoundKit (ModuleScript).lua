--[[
	SoundKit (ModuleScript) — ReplicatedStorage/Modules/SoundKit
	Joue les sons du jeu. Les 10 fichiers audio contiennent plusieurs sons chacun : SoundMap dit où ils se trouvent,
	SoundIds donne les identifiants Roblox. Un fichier sans identifiant reste muet, sans erreur.
	  SoundKit.play("Kick", ballon, 0.8)   joue une fois, puis se supprime
	  SoundKit.create("Rain")              renvoie un Sound à garder (nil s'il n'a pas d'identifiant)
	  SoundKit.music("Nova")               liste des musiques d'un stade
]]

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local SoundIds = require(script.Parent.SoundIds)
local SoundMap = require(script.Parent.SoundMap)

local SoundKit = {}

-- Stades sans musique à eux : celle du stade le plus proche dans l'esprit
local SAME_MUSIC = { Classic = "Cauldron", Pro = "Nova", Urban = "Skyline", Night = "Skyline", International = "Crown" }

-- Accepte 123, "123", "rbxassetid://123" ou l'adresse de la page Roblox ; renvoie nil si la case est vide
function SoundKit.assetId(value)
	local digits = string.match(tostring(value or ""), "%d%d%d%d+")
	return digits and "rbxassetid://" .. digits or nil
end

-- Un Sound limité au passage (from → to) de son fichier
function SoundKit.fromEntry(entry, groupName, parent)
	local id = entry and SoundKit.assetId(SoundIds[entry.file])
	if not id then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.PlaybackRegionsEnabled = true
	sound.PlaybackRegion = NumberRange.new(entry.from, entry.to)
	sound.LoopRegion = NumberRange.new(entry.from, entry.to)
	sound.Looped = entry.looped == true
	sound.Volume = entry.volume or 0.5
	sound.SoundGroup = SoundService:FindFirstChild(groupName)
	sound.Parent = parent or (Players.LocalPlayer and SoundService or workspace)
	return sound
end

function SoundKit.create(name, parent)
	local entry = SoundMap.Effects[name]
	assert(entry, "Son inconnu : " .. tostring(name))
	local sound = SoundKit.fromEntry(entry, "URF_SFX", parent)
	if sound then
		sound.Name = "URF_" .. name
		sound.RollOffMaxDistance = 250
	end
	return sound
end

function SoundKit.play(name, parent, loudness)
	local sound = SoundKit.create(name, parent)
	if not sound then
		return nil
	end
	sound.Volume *= loudness or 1
	sound:Play()
	local entry = SoundMap.Effects[name]
	-- Marge : le fichier peut encore être en train de se charger la première fois
	task.delay(entry.to - entry.from + 6, function()
		sound:Destroy()
	end)
	return sound
end

function SoundKit.music(place)
	return SoundMap.Music[place] or SoundMap.Music[SAME_MUSIC[place]] or SoundMap.Music.Nova
end

return SoundKit
