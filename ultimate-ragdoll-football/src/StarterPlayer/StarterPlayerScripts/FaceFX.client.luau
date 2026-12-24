--[[
	FaceFX (LocalScript) — StarterPlayer/StarterPlayerScripts/FaceFX
	Les visages vivent le match : calme, concentré balle au pied ou en sprint, cri de joie sur un but, déçu quand
	on encaisse, choqué au sol. Les yeux clignent. 100 % visuel, d'après ce que le serveur publie déjà.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Actors = require(Modules:WaitForChild("Actors"))
local BodyRig = require(Modules:WaitForChild("BodyRig"))
local FaceBuilder = require(Modules:WaitForChild("FaceBuilder"))
local Remotes = require(Modules:WaitForChild("Remotes"))

local ball = workspace:WaitForChild("Football"):WaitForChild("Ball")
local matchState = ReplicatedStorage:WaitForChild("MatchState")

local TICK = 0.1
local teamMood = {} -- [camp] = { humeur, fin }
local blink = setmetatable({}, { __mode = "k" }) -- [personnage] = prochain clignement

local function feel(happy, seconds)
	for _, key in { "Home", "Away" } do
		teamMood[key] = { mood = key == happy and "Joie" or "Decu", stop = os.clock() + seconds }
	end
end

Remotes.MatchNotify.OnClientEvent:Connect(function(eventName, payload)
	if typeof(payload) ~= "table" then
		return
	end
	if eventName == "Goal" then
		feel(payload.team, 6)
	elseif eventName == "FullTime" and payload.winner then
		feel(payload.winner, 12)
	end
end)

local function moodOf(actor, character, now)
	if character:GetAttribute("Ragdolled") == true then
		return "Choc"
	end
	local team = teamMood[Actors.teamKey(actor)]
	if team and now < team.stop then
		return team.mood
	end
	local state = matchState:GetAttribute("State")
	if
		ball:GetAttribute("OwnerId") == actor.UserId
		or actor:GetAttribute("Sprinting") == true
		or state == "Penalty"
	then
		return "Concentre"
	end
	return "Calme"
end

while true do
	task.wait(TICK)
	local now = os.clock()
	for _, actor in Actors.getAll() do
		local character = actor.Character
		local body = character and character:FindFirstChild(BodyRig.BodyFolder)
		local plate = body and body:FindFirstChild("Face")
		if plate then
			local mood = moodOf(actor, character, now)
			local nextBlink = blink[character]
			if not nextBlink then
				blink[character] = now + math.random() * 4
			elseif now > nextBlink then
				if now > nextBlink + TICK then
					blink[character] = now + 2 + math.random() * 4
				end
				if mood ~= "Joie" and mood ~= "Choc" then
					mood = "Ferme"
				end
			end
			if plate:GetAttribute("Mood") ~= mood then
				FaceBuilder.set(plate, mood)
			end
		end
	end
end
