--[[
	UIKit (ModuleScript) — ReplicatedStorage/Modules/UIKit
	Boîte à outils d'interface côté client (étape 6) :
	  - palette et briques de base (create, text, button, panel...)
	  - mise à l'échelle automatique (téléphone → écran 4K)
	  - registre des panneaux : le menu principal ouvre n'importe quel panneau par son nom,
	    et un seul panneau est ouvert à la fois
	  - cache de la fiche joueur (ProfileSync) partagé par tous les scripts
	Un ModuleScript requis par plusieurs LocalScripts renvoie la MÊME table : l'état est partagé.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local SoundKit = require(script.Parent.SoundKit)

local UIKit = {}

UIKit.Colors = {
	Dark = Color3.fromRGB(14, 17, 27),
	Card = Color3.fromRGB(26, 31, 46),
	CardLight = Color3.fromRGB(38, 45, 66),
	White = Color3.fromRGB(255, 255, 255),
	Muted = Color3.fromRGB(160, 168, 188),
	Accent = Color3.fromRGB(70, 150, 255),
	Green = Color3.fromRGB(80, 210, 130),
	Red = Color3.fromRGB(255, 90, 75),
	Gold = Color3.fromRGB(255, 200, 70),
}
local C = UIKit.Colors

---------------------------------------------------------------- Briques

function UIKit.create(className, props, children)
	local instance = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			instance[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	instance.Parent = props.Parent
	return instance
end

function UIKit.corner(radius)
	return UIKit.create("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function UIKit.text(props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or Enum.Font.GothamBold
	props.TextColor3 = props.TextColor3 or C.White
	if props.TextSize == nil then
		props.TextScaled = true
	end
	return UIKit.create("TextLabel", props)
end

function UIKit.button(props)
	props.BackgroundColor3 = props.BackgroundColor3 or C.CardLight
	props.Font = props.Font or Enum.Font.GothamBold
	props.TextColor3 = props.TextColor3 or C.White
	props.AutoButtonColor = true
	if props.TextSize == nil then
		props.TextScaled = true
	end
	local b = UIKit.create("TextButton", props, { UIKit.corner(8) })
	UIKit.create("UIPadding", {
		PaddingTop = UDim.new(0, 5),
		PaddingBottom = UDim.new(0, 5),
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
		Parent = b,
	})
	b.Activated:Connect(function()
		SoundKit.play("Click")
	end)
	return b
end

function UIKit.scroll(props)
	props.BackgroundTransparency = 1
	props.BorderSizePixel = 0
	props.ScrollBarThickness = 6
	props.AutomaticCanvasSize = Enum.AutomaticSize.Y
	props.CanvasSize = UDim2.new()
	return UIKit.create("ScrollingFrame", props)
end

function UIKit.clear(container)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

function UIKit.formatNumber(n)
	local s = tostring(math.floor(n))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (formatted:gsub("^ ", ""))
end

-- Nom de la touche sur le clavier du joueur (AZERTY : la touche "Q" américaine s'appelle A)
function UIKit.keyName(keyCode)
	local ok, name = pcall(function()
		return game:GetService("UserInputService"):GetStringForKeyCode(keyCode)
	end)
	return ok and name ~= "" and string.upper(name) or keyCode.Name
end

-- Cadre racine plein écran avec mise à l'échelle selon l'écran
function UIKit.makeRoot(screenGui)
	local root = UIKit.create("Frame", {
		Name = "Root",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = screenGui,
	})
	local scale = UIKit.create("UIScale", { Parent = root })
	local function update()
		local viewport = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.clamp(math.min(viewport.X / 1280, viewport.Y / 720), 0.6, 1.4)
		-- UIScale agrandit aussi ce cadre : taille inverse pour qu'il couvre exactement l'écran
		root.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	update()
	return root
end

-- Fenêtres qui ont besoin de la souris : la caméra du match la libère tant que l'une d'elles est ouverte
local windows = {}
function UIKit.trackWindow(window)
	table.insert(windows, window)
end
function UIKit.isWindowOpen()
	for _, window in windows do
		if window.Visible and window.Parent then
			return true
		end
	end
	return false
end

-- Panneau centré avec titre et bouton fermer. Renvoie panel, content, closeButton
function UIKit.makePanel(root, title, size)
	local panel = UIKit.create("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size,
		BackgroundColor3 = C.Dark,
		BackgroundTransparency = 0.04,
		Visible = false,
		Parent = root,
	}, { UIKit.corner(16), UIKit.create("UIStroke", { Color = C.White, Transparency = 0.85, Thickness = 1.5 }) })
	UIKit.text({
		Position = UDim2.fromOffset(24, 16),
		Size = UDim2.fromOffset(420, 30),
		Font = Enum.Font.GothamBlack,
		Text = title,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	})
	local close = UIKit.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 14),
		Size = UDim2.fromOffset(36, 32),
		Text = "✕",
		Parent = panel,
	})
	local content = UIKit.create("Frame", {
		Name = "Content",
		Position = UDim2.fromOffset(24, 60),
		Size = UDim2.new(1, -48, 1, -76),
		BackgroundTransparency = 1,
		Parent = panel,
	})
	UIKit.trackWindow(panel)
	return panel, content, close
end

---------------------------------------------------------------- Registre des panneaux

local panels = {} -- [name] = setOpen(open)
local openName = nil

function UIKit.registerPanel(name, setOpen)
	panels[name] = setOpen
end

function UIKit.open(name)
	for otherName, setOpen in panels do
		if otherName ~= name then
			setOpen(false)
		end
	end
	openName = name
	if panels[name] then
		SoundKit.play("Open")
		panels[name](true)
	end
end

function UIKit.close(name)
	if panels[name] then
		panels[name](false)
	end
	if openName == name then
		openName = nil
	end
end

function UIKit.closeAll()
	for _, setOpen in panels do
		setOpen(false)
	end
	openName = nil
end

---------------------------------------------------------------- Fiche joueur partagée

local profile = nil
local profileCallbacks = {}

function UIKit.getProfile()
	return profile
end

function UIKit.onProfile(callback)
	table.insert(profileCallbacks, callback)
	if profile then
		task.spawn(callback, profile)
	end
end

if RunService:IsClient() then
	task.spawn(function()
		local Remotes = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Remotes"))
		Remotes.ProfileSync.OnClientEvent:Connect(function(data)
			if typeof(data) ~= "table" then
				return
			end
			profile = data
			for _, callback in profileCallbacks do
				task.spawn(callback, data)
			end
		end)
	end)
end

return UIKit
