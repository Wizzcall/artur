-- Aides en jouant : une phrase courte au bon moment, et une flèche vers le prochain objectif.
-- Seulement pendant les premières parties. Chaque aide n'apparaît qu'une fois par partie.
local Players = game:GetService("Players")

local Tips = {}

local FIRST_GAMES = 3
local SHOW = 7

local ui, card, arrow
local games, forced = nil, nil
local seen = {}
local queue, busyUntil = {}, 0
local state = { phase = "LOBBY", playing = false, dead = false, evil = false, carrying = false, placed = 0 }

function Tips.enabled()
	if forced ~= nil then
		return forced
	end
	return games ~= nil and games < FIRST_GAMES
end

function Tips.load(count) -- parties déjà jouées, selon la sauvegarde
	games = count
end

function Tips.set(on)
	forced = on
	if not on then
		queue, busyUntil = {}, 0
		card.Visible, arrow.Enabled = false, false
	end
end

function Tips.show(key, delay)
	if not Tips.enabled() or seen[key] then
		return
	end
	seen[key] = true
	table.insert(queue, { key = key, at = os.clock() + (delay or 0), phase = state.phase })
end

-- Remplace la phrase en cours : l'action attendue vient d'être faite
local function now(key)
	busyUntil = 0
	Tips.show(key)
end

function Tips.role(evil, killer)
	state.evil, state.killer = evil, killer
end

function Tips.phase(name, playing, dead)
	local before = state.phase
	state.phase, state.playing, state.dead = name, playing, dead
	if name == "LOBBY" then
		seen, queue, busyUntil = {}, {}, 0
		state.evil, state.killer, state.carrying, state.placed = false, false, false, 0
	end
	if not playing or name == before then
		return
	end
	busyUntil = 0
	if dead then
		if name == "HUNT" then
			Tips.show("tip.ghost", 1)
		end
	elseif name == "CALM" then
		Tips.show(if state.killer then "tip.killer" elseif state.evil then "tip.double" else "tip.fuse", 13.5) -- après la carte du rôle
	elseif name == "HUNT" then
		Tips.show(if state.killer then "tip.killer.hunt" elseif state.evil then "tip.double.hunt" else "tip.hunt", 3.5)
		if not state.evil then
			Tips.show("tip.hide", 12)
		end
	elseif name == "VOTE" then
		Tips.show("tip.vote")
	end
end

function Tips.trial(suspect)
	Tips.show(if suspect then "tip.suspect" else "tip.voter", 1)
end

function Tips.carry(carrying)
	state.carrying = carrying
	if carrying then
		now("tip.place")
	else
		state.placed += 1
		now("tip.placed")
	end
end

function Tips.drop()
	state.carrying = false
end

-- Le prochain objectif : un fusible, ou le générateur si tu en portes un
local function goal()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local map = workspace:FindFirstChild("Map")
	local arena = map and map:FindFirstChild("Arena")
	if not root or not arena then
		return nil
	end
	local wanted = if state.carrying then "prompt.generator" else "prompt.fuse"
	local nearest, best = nil, math.huge
	for _, object in arena:GetDescendants() do
		if object:IsA("ProximityPrompt") and object.Enabled and object:GetAttribute("ObjectKey") == wanted then
			local part = object.Parent
			if part:IsA("BasePart") then
				local offset = part.Position - root.Position
				-- Un fusible d'un autre étage serait un mauvais premier conseil
				local distance = offset.Magnitude + math.abs(offset.Y) * 6
				if distance < best then
					nearest, best = part, distance
				end
			end
		end
	end
	return nearest, root
end

function Tips.step()
	local clock = os.clock()
	if clock >= busyUntil then
		card.Visible = false
		while queue[1] and queue[1].phase ~= state.phase do
			table.remove(queue, 1)
		end
		if queue[1] and clock >= queue[1].at then
			card.Text = "💡 " .. ui.t(table.remove(queue, 1).key)
			card.Visible = true
			busyUntil = clock + SHOW
		end
	end
	-- La flèche s'arrête après deux fusibles : le joueur a compris
	local helping = Tips.enabled() and state.playing and not state.dead and not state.evil and state.placed < 2 and state.phase == "CALM"
	local part, root
	if helping then
		part, root = goal()
	end
	arrow.Enabled = part ~= nil
	arrow.Adornee = part
	if part then
		arrow.TextLabel.Text = math.floor((part.Position - root.Position).Magnitude / 3.5) .. " m\n⬇"
	end
end

-- ui = { gui, label, t }
function Tips.start(tools)
	ui = tools
	card = ui.label(ui.gui, UDim2.fromScale(0.5, 0.33), UDim2.fromScale(0.46, 0.075), 22, Color3.fromRGB(22, 48, 78))
	card.Name = "Tip"
	card.Visible = false
	arrow = Instance.new("BillboardGui")
	arrow.Name = "TipArrow"
	arrow.Size = UDim2.fromOffset(90, 60)
	arrow.StudsOffset = Vector3.new(0, 3, 0)
	arrow.AlwaysOnTop = true
	arrow.ResetOnSpawn = false
	arrow.Enabled = false
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.TextScaled = true
	text.Font = Enum.Font.GothamBlack
	text.TextColor3 = Color3.fromRGB(236, 190, 84)
	text.TextStrokeTransparency = 0.2
	text.Parent = arrow
	arrow.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	task.spawn(function()
		while true do
			Tips.step()
			task.wait(0.3)
		end
	end)
end

return Tips
