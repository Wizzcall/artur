-- Vocal de proximité, câblé à la main : sans fil entre le micro et le personnage, personne
-- n'entend. C'est ce qui permet de faire taire les deux copies, dont la voix trahirait le Double.
-- Le vocal par défaut est coupé (default.project.json). Rien ne se passe tant que le micro
-- n'est pas activé dans le Creator Hub.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Voice = {}
local allowed = {}
local wires = {}
local ghosts = {} -- les morts parlent entre eux : même maison, autre groupe d'écoute

local function connect(player)
	if wires[player] then
		wires[player]:Destroy()
		wires[player] = nil
	end
	local input = player:FindFirstChild("VoiceInput")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not input or not root or not allowed[player] then
		return
	end
	local emitter = root:FindFirstChild("VoiceEmitter")
	if not emitter then
		emitter = Instance.new("AudioEmitter")
		emitter.Name = "VoiceEmitter"
		emitter.AudioInteractionGroup = if ghosts[player] then "Ghosts" else ""
		emitter:SetDistanceAttenuation({ [0] = 1, [12] = 0.8, [Config.VoiceRange] = 0 })
		emitter.Parent = root
	end
	local wire = Instance.new("Wire")
	wire.SourceInstance = input
	wire.TargetInstance = emitter
	wire.Parent = emitter
	wires[player] = wire
end

local function safely(player)
	local ok, message = pcall(connect, player)
	if not ok then
		warn("Vocal indisponible : " .. tostring(message))
	end
end

function Voice.allow(player, on)
	allowed[player] = on
	safely(player)
end

-- À appeler avant de lui donner un nouveau corps : la voix est refaite avec lui
function Voice.ghost(player, on)
	ghosts[player] = on or nil
end

function Voice.start()
	local function add(player)
		allowed[player] = true
		pcall(function()
			local input = Instance.new("AudioDeviceInput")
			input.Name = "VoiceInput"
			input.Player = player
			input.Parent = player
		end)
		player.CharacterAdded:Connect(function(character)
			if character:WaitForChild("HumanoidRootPart", 10) then
				safely(player)
			end
		end)
		safely(player)
	end
	Players.PlayerAdded:Connect(add)
	for _, player in Players:GetPlayers() do
		add(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		allowed[player], wires[player], ghosts[player] = nil, nil, nil
	end)
end

return Voice
