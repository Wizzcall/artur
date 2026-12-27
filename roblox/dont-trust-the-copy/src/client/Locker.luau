-- « Mon monstre » : ton niveau, et le look et le cri que tu portes quand tu es le Double.
-- Un premier clic montre l'article, un deuxième l'achète.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Creature = require(Shared:WaitForChild("Creature"))
local Levels = require(Shared:WaitForChild("Levels"))
local Mutation = require(script.Parent:WaitForChild("Mutation"))

local Locker = {}

local GREEN, BLUE, GREY, ORANGE = Color3.fromRGB(60, 200, 110), Color3.fromRGB(60, 130, 235), Color3.fromRGB(70, 65, 90), Color3.fromRGB(235, 135, 35)

-- ui = { gui, button, label, t, send }
function Locker.start(ui)
	local t = ui.t
	local profile = { coins = 0, owned = {}, xp = 0, look = "map", cry = "wild" }
	local chosen = {} -- article en cours d'achat, par emplacement
	local shownLook = "map"
	local panel = Instance.new("Frame")
	panel.Name = "Locker"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position, panel.Size = UDim2.fromScale(0.53, 0.55), UDim2.fromScale(0.64, 0.64)
	panel.BackgroundColor3, panel.BackgroundTransparency = Color3.fromRGB(14, 12, 20), 0.06
	panel.Visible = false
	panel.ZIndex = 10
	panel.Parent = ui.gui
	Locker.panel = panel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = panel
	local head = ui.label(panel, UDim2.fromScale(0.5, 0.02), UDim2.fromScale(0.94, 0.11), 24)
	head.ZIndex, head.TextColor3 = 11, Color3.fromRGB(255, 205, 60)

	local view = Instance.new("ViewportFrame")
	view.Position, view.Size = UDim2.fromScale(0.02, 0.15), UDim2.fromScale(0.3, 0.82)
	view.BackgroundColor3 = Color3.fromRGB(24, 20, 32)
	view.Ambient, view.LightColor = Color3.fromRGB(110, 106, 120), Color3.fromRGB(255, 236, 220)
	view.LightDirection = Vector3.new(0.4, -0.5, 1)
	view.ZIndex = 11
	view.Parent = panel
	local camera = Instance.new("Camera")
	camera.FieldOfView = 46
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 6, -15.5), Vector3.new(0, 5.4, 0))
	camera.Parent = view
	view.CurrentCamera = camera
	local rig, built
	RunService.RenderStepped:Connect(function()
		if not panel.Visible or not ui.gui.Enabled then
			return
		end
		-- « Selon la map » : le look du chalet sert d'exemple
		local look = if shownLook == "map" then "cabin" else shownLook
		if built ~= look then
			if rig then
				rig.model:Destroy()
			end
			rig, built = Creature.build(look), look
			rig.model.Parent = view
		end
		local now = os.clock()
		Creature.pose(rig, CFrame.Angles(0, math.sin(now * 0.7) * 0.7, 0), 0, 0, 0.25 + math.sin(now) * 0.15, 0.15 + math.sin(now * 1.7) * 0.1, 0.4)
	end)

	local cards = {}
	local draw
	local function row(slot, list, y)
		local caption = ui.label(panel, UDim2.fromScale(0.66, y), UDim2.fromScale(0.62, 0.07), 20)
		caption.Text, caption.ZIndex = t("locker." .. slot), 11
		for i, item in list do
			local card
			card = ui.button(panel, "", GREY, function()
				if slot == "look" then
					shownLook = item.id
				else
					local stop = Mutation.cry(0.8, item.id)
					task.delay(1.6, function()
						stop(0.3)
					end)
				end
				local level = Levels.of(profile.xp)
				if Levels.has(slot, item, level, profile.owned) or chosen[slot] == item.id then
					chosen[slot] = nil
					ui.send("monster", { slot = slot, id = item.id })
				else
					chosen[slot] = item.id
				end
				draw()
			end)
			local column, line = (i - 1) % 3, math.floor((i - 1) / 3)
			card.Position = UDim2.fromScale(0.345 + column * 0.215, y + 0.08 + line * 0.165)
			card.Size = UDim2.fromScale(0.2, 0.15)
			card.ZIndex = 11
			table.insert(cards, { card, slot, item })
		end
	end
	row("look", Config.Looks, 0.13)
	row("cry", Config.Cries, 0.56)

	function draw()
		local level, into, need = Levels.of(profile.xp)
		head.Text = "⭐ " .. t({ k = "report.level", n = level }) .. " · " .. t(Levels.title(level)) .. "   " .. into .. "/" .. need .. " XP   " .. profile.coins .. " 🪙"
		for _, entry in cards do
			local card, slot, item = entry[1], entry[2], entry[3]
			local worn = profile[slot] == item.id
			local has = Levels.has(slot, item, level, profile.owned)
			local status = if worn
				then t("shop.equipped")
				elseif has then t("shop.equip")
				elseif chosen[slot] == item.id then t({ k = "locker.buy", price = item.price })
				else t({ k = "locker.locked", n = item.level, price = item.price })
			card.Text = item.icon .. " " .. t(slot .. "." .. item.id) .. "\n" .. status
			card.BackgroundColor3 = if worn then GREEN elseif has then BLUE elseif chosen[slot] == item.id then ORANGE else GREY
		end
	end
	draw()

	function Locker.update(data)
		profile = { coins = data.coins, owned = data.owned, xp = data.xp or 0, look = data.look or "map", cry = data.cry or "wild" }
		draw()
	end
	function Locker.toggle(on)
		panel.Visible = if on == nil then not panel.Visible else on
		if panel.Visible then
			chosen = {}
			shownLook = profile.look
			draw()
		end
	end
end

return Locker
