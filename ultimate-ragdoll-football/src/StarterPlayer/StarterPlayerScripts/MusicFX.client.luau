--[[
	MusicFX (LocalScript) — StarterPlayer/StarterPlayerScripts/MusicFX
	La musique du jeu, chez chaque joueur :
	  - chaque stade a ses trois morceaux, joués l'un après l'autre ; le menu a les siens ;
	  - discrète pendant le jeu, elle monte sur un but, à la dernière minute, aux tirs au but et à la fin du match ;
	  - battements de cœur pendant les tirs au but et les derniers instants.
	Le volume général est celui de RÉGLAGES (groupe URF_Music).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local SoundKit = require(Modules:WaitForChild("SoundKit"))

local player = Players.LocalPlayer
local matchState = ReplicatedStorage:WaitForChild("MatchState")
SoundService:WaitForChild("URF_Music", 5)

local LEVELS = {
	Waiting = 0.4,
	Kickoff = 0.4,
	Overtime = 0.3,
	Goal = 0.6,
	FullTime = 0.6,
	Penalty = 0.36,
	PenaltyKick = 0.36,
	Training = 0.26,
	FreePlay = 0.26,
}
local MENU, PLAY, LAST_MINUTE = 0.45, 0.16, 0.32
local INTRO, SILENCE = 0.55, 0.04
local LAST_SECONDS = 30
local HEART_SECONDS = 10

local place, tracks, index = nil, nil, 0
local current, currentEnd = nil, 0
local heartbeat = SoundKit.create("Heartbeat")

local function inMenu()
	return player:GetAttribute("InGame") ~= true
end

local function lastSeconds(limit)
	local left = matchState:GetAttribute("TimeLeft") or math.huge
	return matchState:GetAttribute("State") == "Playing" and left > 0 and left <= limit
end

local function level()
	if inMenu() then
		return MENU
	end
	local scene = player:GetAttribute("Scene")
	if scene == "Intro" then
		return INTRO
	elseif scene == "LastShot" or scene == "SlowShot" then
		return SILENCE -- seulement les battements de cœur
	end
	if lastSeconds(LAST_SECONDS) then
		return LAST_MINUTE
	end
	return LEVELS[matchState:GetAttribute("State")] or PLAY -- jeu, fautes, remises en jeu
end

local function fade(sound, volume, seconds)
	TweenService:Create(sound, TweenInfo.new(seconds), { Volume = volume }):Play()
end

local function stopCurrent(seconds)
	local old = current
	current = nil
	if old then
		fade(old, 0, seconds)
		task.delay(seconds + 0.1, function()
			old:Destroy()
		end)
	end
end

local function nextTrack()
	index = index % #tracks + 1
	local entry = tracks[index]
	current = SoundKit.fromEntry(entry, "URF_Music")
	if not current then
		return
	end
	current.Name = "URF_Track"
	current.Volume = 0
	-- Le compte à rebours du morceau ne commence qu'une fois le fichier chargé
	currentEnd = math.huge
	local sound = current
	sound:Play()
	fade(sound, level(), 1.2)
	task.spawn(function()
		while sound.Parent and not sound.IsLoaded do
			task.wait(0.1)
		end
		if current == sound then
			currentEnd = os.clock() + entry.to - entry.from
		end
	end)
end

local function update()
	local wanted = inMenu() and "Menu" or matchState:GetAttribute("StadiumId") or "Nova"
	if wanted ~= place then
		place = wanted
		stopCurrent(1)
		tracks = SoundKit.music(wanted)
		index = math.random(0, #tracks - 1) -- on n'entend pas toujours le même en premier
		if wanted == "Menu" then
			index = 0
		end
		nextTrack()
	elseif current then
		fade(current, level(), matchState:GetAttribute("State") == "Goal" and 0.25 or 1.5)
	end
	if heartbeat then
		local state = matchState:GetAttribute("State")
		local tense = not inMenu() and (state == "Penalty" or state == "PenaltyKick" or lastSeconds(HEART_SECONDS))
		if tense and not heartbeat.IsPlaying then
			heartbeat:Play()
		elseif not tense and heartbeat.IsPlaying then
			heartbeat:Stop()
		end
	end
end

for _, name in { "State", "StadiumId" } do
	matchState:GetAttributeChangedSignal(name):Connect(update)
end
matchState:GetAttributeChangedSignal("TimeLeft"):Connect(function()
	local left = matchState:GetAttribute("TimeLeft")
	if left == LAST_SECONDS or left == HEART_SECONDS then
		update()
	end
end)
player:GetAttributeChangedSignal("InGame"):Connect(update)
player:GetAttributeChangedSignal("Scene"):Connect(update)
update()

while task.wait(0.2) do
	if current and os.clock() >= currentEnd then
		current:Destroy()
		current = nil
		task.wait(0.6)
		-- Le stade a pu changer pendant ce silence : update a alors déjà lancé un morceau
		if not current then
			nextTrack()
		end
	end
end
