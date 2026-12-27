-- Studio seulement : l'écran de diagnostic. Il dit ce qui a chargé, ce qui a échoué,
-- garde les dernières erreurs, et fait écouter chaque son avec son nom.
local ContentProvider = game:GetService("ContentProvider")
local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Sfx = require(Shared:WaitForChild("Sfx"))
local Faces = require(script.Parent:WaitForChild("Faces"))
local Materials = require(script.Parent:WaitForChild("Materials"))
local Paintings = require(script.Parent:WaitForChild("Paintings"))
local Sculpt = require(script.Parent:WaitForChild("Sculpt"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Doctor = {}

local errors = {}
LogService.MessageOut:Connect(function(message, kind)
	if kind == Enum.MessageType.MessageError then
		table.insert(errors, 1, string.sub(message, 1, 150))
		errors[5] = nil
	end
end)

-- Les familles de sons qu'on entend quand ça fait peur
local FAMILIES = {
	{ "montée", Sounds.Dread.rise }, { "nappe", Sounds.Dread.swell }, { "boum", Sounds.Dread.boom },
	{ "impact", Sounds.Dread.hit }, { "murmures", Sounds.Dread.whispers }, { "piqûre", Sounds.Haunt.sting },
	{ "ruée", Sounds.Haunt.rush }, { "voix", Sounds.Monster.voice }, { "souffle", Sounds.Haunt.breath },
	{ "poursuite", Sounds.Music.CHASE[1] }, { "cri monstre", Sounds.Monster.cry }, { "basse", Sounds.Monster.bass },
	{ "cri humain", Sounds.Scream }, { "musique calme", Sounds.Music.CALM[1] }, { "musique chasse", Sounds.Music.HUNT[1] },
}

local function checkSounds()
	local list, failed = {}, {}
	for _, family in FAMILIES do
		for i, id in family[2] do
			local sound = Instance.new("Sound")
			sound.SoundId = id
			sound.Name = family[1] .. " " .. i
			table.insert(list, sound)
		end
	end
	for _, sound in list do
		pcall(function()
			ContentProvider:PreloadAsync({ sound }, function(_, status)
				if status ~= Enum.AssetFetchStatus.Success then
					table.insert(failed, sound.Name)
				end
			end)
		end)
	end
	return #list, failed
end

local panel
function Doctor.toggle(gui)
	if panel then
		panel:Destroy()
		panel = nil
		return
	end
	local mine = Ui.panel(gui, UDim2.fromScale(0.5, 0.52), UDim2.fromScale(0.7, 0.8), 50)
	panel = mine
	mine.Name = "Doctor"
	local text = Ui.label(mine, UDim2.fromScale(0.5, 0.03), UDim2.fromScale(0.94, 0.5), 17)
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.ZIndex = 51
	local soundLine = "⏳ Sons : vérification…"
	local function draw()
		local character = Players.LocalPlayer.Character
		local photos, wanted = Materials.status()
		local canvases, hung = Paintings.status()
		local copy = Faces.get(Players.LocalPlayer.DisplayName)
		text.Text = table.concat({
			"DIAGNOSTIC — version " .. Config.Version,
			(if Sculpt.ok then "✅" else "❌") .. " Monstre : " .. Sculpt.status,
			(if copy then "✅" else "❌") .. " Ton avatar : " .. (if copy then "copie possible" elseif character then "copie refusée" else "pas de personnage"),
			"• Visages gardés dans cette partie : " .. Faces.count(),
			soundLine,
			(if photos == wanted then "✅" else "⚠️") .. " Textures photo : " .. photos .. " sur " .. wanted,
			(if canvases == hung then "✅" else "⚠️") .. " Tableaux : " .. canvases .. " sur " .. hung,
			if #errors == 0 then "✅ Aucune erreur" else "❌ Erreurs :\n" .. table.concat(errors, "\n"),
		}, "\n")
		if copy then
			copy:Destroy()
		end
	end
	draw()
	task.spawn(function()
		local total, failed = checkSounds()
		soundLine = if #failed == 0
			then "✅ Sons : " .. total .. " sur " .. total
			else "❌ Sons muets : " .. table.concat(failed, ", ")
		if panel == mine then
			draw()
		end
	end)
	-- Un clic joue le son suivant de la famille, et le bouton affiche lequel
	local playing = {}
	local function hush()
		for _, sound in playing do
			sound:Destroy()
		end
		playing = {}
	end
	for i, family in FAMILIES do
		local turn, b = 0, nil
		b = Ui.button(mine, family[1], Ui.Color.violet, function()
			turn = turn % #family[2] + 1
			b.Text = family[1] .. " " .. turn .. "/" .. #family[2]
			hush()
			if family[2] == Sounds.Monster.cry then
				Sfx.roar(1, 1, nil, turn) -- exactement comme en jeu
			else
				playing = { Sfx.play({ family[2][turn] }, if family[2] == Sounds.Scream then 2.1 else 1, nil, 1) }
			end
		end)
		b.Size = UDim2.fromScale(0.178, 0.09)
		b.Position = UDim2.fromScale(0.03 + (i - 1) % 5 * 0.19, 0.55 + math.floor((i - 1) / 5) * 0.105)
		b.ZIndex = 51
	end
	Ui.close(mine, function()
		hush()
		Doctor.toggle(gui)
	end)
end

return Doctor
