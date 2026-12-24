--[[
	WeatherPicker (ModuleScript, client) — ReplicatedStorage/Modules/WeatherPicker
	Choix de la météo avant le match : une case par météo, plus « Hasard ». Utilisé par le menu principal et MODES DE JEU.
	WeatherPicker.build(parent, colonnes) : remplit « parent » (un Frame) et suit la fiche du joueur.
]]

local Modules = script.Parent
local Remotes = require(Modules.Remotes)
local StadiumDefinitions = require(Modules.StadiumDefinitions)
local UIKit = require(Modules.UIKit)

local WeatherPicker = {}

local C = UIKit.Colors
local SUN, CLOUD, DARK_CLOUD =
	Color3.fromRGB(255, 205, 70), Color3.fromRGB(225, 232, 245), Color3.fromRGB(120, 130, 155)
local WATER = Color3.fromRGB(90, 170, 255)

local HINTS = {
	Random = "Une météo différente à chaque match.",
	Clear = "Le ballon roule normalement.",
	Cloudy = "Le ballon roule normalement.",
	Rain = "Herbe mouillée : le ballon file.",
	Storm = "Éclairs, et un ballon très rapide.",
	Snow = "Le ballon ralentit dans la neige.",
	Fog = "On voit moins loin.",
}

---------------------------------------------------------------- Dessins (sans image)

local function shape(icon, x, y, w, h, color, rotation, round)
	return UIKit.create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Rotation = rotation or 0,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = icon,
	}, { UIKit.create("UICorner", { CornerRadius = UDim.new(round or 0.5, 0) }) })
end

local function cloud(icon, color, y)
	shape(icon, 16, y, 16, 16, color)
	shape(icon, 24, y - 4, 20, 20, color)
	shape(icon, 34, y + 1, 15, 15, color)
	shape(icon, 24, y + 4, 32, 10, color)
end

local DRAW = {}
function DRAW.Clear(icon)
	for i = 0, 7 do
		local angle = i * math.pi / 4
		shape(icon, 24 + math.cos(angle) * 15, 18 + math.sin(angle) * 15, 7, 3, SUN, math.deg(angle))
	end
	shape(icon, 24, 18, 18, 18, SUN)
end
function DRAW.Cloudy(icon)
	shape(icon, 33, 11, 16, 16, SUN)
	cloud(icon, CLOUD, 21)
end
function DRAW.Rain(icon)
	cloud(icon, CLOUD, 14)
	for i = 0, 2 do
		shape(icon, 15 + i * 9, 30, 3, 9, WATER, 15)
	end
end
function DRAW.Storm(icon)
	cloud(icon, DARK_CLOUD, 14)
	shape(icon, 26, 24, 4, 12, SUN, 25, 0.2)
	shape(icon, 22, 32, 4, 12, SUN, 25, 0.2)
	shape(icon, 24, 28, 9, 4, SUN, 0, 0.2)
end
function DRAW.Snow(icon)
	cloud(icon, CLOUD, 13)
	for i, y in { 28, 33, 27 } do
		shape(icon, 6 + i * 9, y, 6, 6, Color3.new(1, 1, 1))
	end
end
function DRAW.Fog(icon)
	for i, width in { 24, 34, 28, 20 } do
		shape(icon, 24 + (i % 2 == 0 and 3 or -2), i * 8, width, 4, CLOUD)
	end
end
function DRAW.Random(icon)
	shape(icon, 24, 18, 30, 30, C.White, 12, 0.2)
	for _, dot in { { 17, 10 }, { 32, 13 }, { 24, 18 }, { 16, 24 }, { 30, 27 } } do
		shape(icon, dot[1], dot[2], 6, 6, C.Dark)
	end
end

---------------------------------------------------------------- Choix

local current = StadiumDefinitions.RandomChoice
local refreshers = {}
local lastClick = -math.huge

local function refreshAll()
	for _, refresh in refreshers do
		refresh()
	end
end

UIKit.onProfile(function(profile)
	-- Juste après un clic, la fiche reçue peut encore être l'ancienne
	if StadiumDefinitions.isWeatherChoice(profile.Weather) and os.clock() - lastClick > 1.5 then
		current = profile.Weather
		refreshAll()
	end
end)

function WeatherPicker.build(parent, columns)
	local choices = StadiumDefinitions.weatherChoices()
	local rows = math.ceil(#choices / columns)
	UIKit.text({
		Size = UDim2.new(0, 90, 0, 20),
		Font = Enum.Font.GothamBlack,
		Text = "MÉTÉO",
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = parent,
	})
	local hint = UIKit.text({
		Position = UDim2.fromOffset(96, 2),
		Size = UDim2.new(1, -96, 0, 16),
		Font = Enum.Font.GothamMedium,
		TextColor3 = C.Muted,
		TextSize = 14,
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = parent,
	})
	local grid = UIKit.create("Frame", {
		Position = UDim2.fromOffset(0, 28),
		Size = UDim2.new(1, 0, 1, -28),
		BackgroundTransparency = 1,
		Parent = parent,
	}, {
		UIKit.create("UIGridLayout", {
			CellSize = UDim2.new(1 / columns, -8, 1 / rows, -8),
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local tiles = {}
	for index, choice in choices do
		local tile = UIKit.button({
			Name = choice,
			LayoutOrder = index,
			Text = "",
			Selectable = true,
			Parent = grid,
		})
		tile:FindFirstChildOfClass("UIPadding"):Destroy()
		local stroke = UIKit.create("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = C.White,
			Thickness = 2,
			Transparency = 1,
			Parent = tile,
		})
		local icon = UIKit.create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 8),
			Size = UDim2.fromOffset(48, 38),
			BackgroundTransparency = 1,
			Parent = tile,
		})
		DRAW[choice](icon)
		UIKit.text({
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 2, 1, -5),
			Size = UDim2.new(1, -4, 0, 16),
			Text = choice == StadiumDefinitions.RandomChoice and "Hasard" or StadiumDefinitions.Weathers[choice].name,
			TextSize = 13,
			ZIndex = 3,
			Parent = tile,
		})
		tile.Activated:Connect(function()
			lastClick = os.clock()
			current = choice
			refreshAll()
			Remotes.ChooseWeather:FireServer(choice)
		end)
		tiles[choice] = { tile = tile, stroke = stroke }
	end
	local function refresh()
		hint.Text = HINTS[current]
		for choice, info in tiles do
			local selected = choice == current
			info.tile.BackgroundColor3 = selected and C.Accent or C.CardLight
			info.stroke.Transparency = selected and 0 or 1
		end
	end
	table.insert(refreshers, refresh)
	refresh()
end

return WeatherPicker
