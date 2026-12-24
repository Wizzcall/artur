-- Sons et musiques : chaque fichier a sa case, la musique suit le stade et le moment du match.
local Sim = require("./roblox")
local fs = require("@lune/fs")
Sim.start({ studio = true })
Sim.run(1)
local SoundIds, SoundMap, SoundKit = Sim.module("SoundIds"), Sim.module("SoundMap"), Sim.module("SoundKit")
local failures = 0
local function check(name, ok, detail)
	print(ok and "  ✓" or "  ✗", name, detail or "")
	failures += ok and 0 or 1
end

-- Identifiants livrés : vides ou de vrais nombres, jamais deux fois le même
local seen = {}
for file, value in SoundIds do
	check("numéro " .. file, value == "" or (string.match(value, "^%d+$") ~= nil and not seen[value]), value)
	seen[value] = true
end
-- Cases vides : rien ne joue, rien ne plante
for file in SoundIds do
	SoundIds[file] = ""
end
check("sans identifiant : muet", SoundKit.play("Kick") == nil and SoundKit.create("Rain") == nil)
local files = {}
for _, entry in SoundMap.Effects do
	files[entry.file] = true
end
local places, tracks = 0, 0
for place, list in SoundMap.Music do
	places += 1
	tracks += #list
	check("musiques " .. place, #list >= 2 and #list <= 3, #list)
	for _, entry in list do
		files[entry.file] = true
		check("  " .. entry.title, entry.to - entry.from > 45, string.format("%.0f s", entry.to - entry.from))
	end
end
print(places, "lieux", tracks, "musiques")
local number, ids = 100000, {}
for file in files do
	check("fichier et case " .. file, fs.isFile("audio/" .. file .. ".ogg") and SoundIds[file] == "")
	number += 1
	ids[file] = ({
		tostring(number),
		number,
		"rbxassetid://" .. number,
		"https://create.roblox.com/store/asset/" .. number .. "/Son",
	})[number % 4 + 1]
end
local function fill(module)
	for file, value in ids do
		module[file] = value
	end
end
fill(SoundIds)
Sim.prepare = { SoundIds = fill }
for file in SoundIds do
	check("case utile " .. file, files[file] == true)
end
for file, value in SoundIds do
	if SoundKit.assetId(value) == nil or #SoundKit.assetId(value) ~= #"rbxassetid://100000" then
		check("identifiant lu " .. file, false, value)
	end
end

local player = Sim.addPlayer(-1, "Testeur")
Sim.startClient(player)
Sim.run(3)
local service = Sim.services.SoundService
local state = Sim.services.ReplicatedStorage.MatchState
local function track()
	local found, count = nil, 0
	for _, child in service:GetChildren() do
		if child.Name == "URF_Track" then
			found, count = child, count + 1
		end
	end
	return found, count
end
local function plays(place)
	local sound = track()
	if not sound then
		return false
	end
	for _, entry in SoundKit.music(place) do
		if
			math.abs(entry.from - sound.PlaybackRegion.Min) < 0.01
			and sound.SoundId == SoundKit.assetId(SoundIds[entry.file])
		then
			return true
		end
	end
	return false
end
check("menu : musique du menu", plays("Menu"))
Sim.services.ReplicatedStorage.RemoteEvents.EnterGame:FireServer()
Sim.run(3)
local stadium = state:GetAttribute("StadiumId")
check("match : musique du stade " .. stadium, plays(stadium))
local _, count = track()
check("un seul morceau à la fois", count == 1, count)

-- Volumes selon le moment, relevés pendant un vrai match, et succession des morceaux
local loud, heard = {}, {}
Sim.run(240, function()
	local sound, n = track()
	if n > 1 then
		loud.double = true
	end
	if sound then
		local s = state:GetAttribute("State")
		loud[s] = math.max(loud[s] or 0, sound.Volume)
		heard[sound.PlaybackRegion.Min] = true
	end
end)
for name, value in loud do
	print("   ", name, value)
end
local different = 0
for _ in heard do
	different += 1
end
check("les trois morceaux s'enchaînent", different == 3, different)
check("jamais deux morceaux", loud.double == nil)
-- L'entrée des joueurs finie, plus rien côté serveur ne change l'état pendant les essais
check(
	"coup d'envoi",
	Sim.run(40, nil, function()
		return state:GetAttribute("State") == "Playing"
	end)
)
Sim.run(3)
check("discrète pendant le jeu", track().Volume < 0.2, track().Volume)
state:SetAttribute("State", "Goal")
Sim.run(0.5)
check("plus forte sur un but", track().Volume > 0.5, track().Volume)
-- Le match continue côté serveur : l'état est tenu à chaque image
Sim.run(3, function()
	state:SetAttribute("State", "Penalty")
end)
local heart = service:FindFirstChild("URF_Heartbeat")
check("tirs au but : cœur", heart and heart.IsPlaying == true and heart.Looped, track().Volume)
Sim.run(3, function()
	state:SetAttribute("State", "Playing")
end)
check("cœur arrêté ensuite", not heart.IsPlaying)
for _, message in Sim.errors do
	check("erreur", false, tostring(message))
end
state:SetAttribute("StadiumId", "Volcano")
Sim.run(3)
check("changement de stade", plays("Volcano"))
for _, name in { "Classic", "Pro", "Urban", "Night", "International" } do
	check("stade sans musique à lui " .. name, #SoundKit.music(name) == 3)
end
print(failures == 0 and "SONS OK" or failures .. " ÉCHEC(S)")
if failures > 0 then
	require("@lune/process").exit(1)
end
