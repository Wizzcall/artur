--[[
	PlayerCard (ModuleScript, côté client) — ReplicatedStorage/Modules/PlayerCard
	La carte de joueur : note générale, poste, six notes et le vrai personnage en 3D qui respire.
	Même carte partout : menu principal (en volume, dans le vestiaire), fiche du joueur, homme du match.
	Toutes les tailles sont proportionnelles : la carte garde son allure à n'importe quelle taille.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local AppearanceBuilder = require(Modules:WaitForChild("AppearanceBuilder"))
local BodyMotion = require(Modules:WaitForChild("BodyMotion"))
local BodyRig = require(Modules:WaitForChild("BodyRig"))
local CustomizationDefinitions = require(Modules:WaitForChild("CustomizationDefinitions"))
local NationData = require(Modules:WaitForChild("NationData"))
local Poses = require(Modules:WaitForChild("Poses"))
local StatsDefinitions = require(Modules:WaitForChild("StatsDefinitions"))
local UIKit = require(Modules:WaitForChild("UIKit"))

local PlayerCard = {}
PlayerCard.Ratio = 1.4 -- hauteur / largeur

local C = UIKit.Colors
local SILVER = Color3.fromRGB(190, 202, 220)

-- La couleur de la carte suit la note générale
function PlayerCard.accent(overall)
	return overall >= 85 and C.Gold or overall >= 75 and C.Accent or SILVER
end

-- Tenue du joueur local : { appearance, outfit }
function PlayerCard.ownLook(profile)
	profile = profile or UIKit.getProfile()
	local appearance = CustomizationDefinitions.migrateAppearance(
		profile and profile.Appearance or CustomizationDefinitions.DefaultAppearance
	)
	return appearance, NationData.resolveKit(appearance, { seed = Players.LocalPlayer.UserId })
end

-- Tout ce que montre la carte du joueur local
function PlayerCard.ownData(profile)
	profile = profile or UIKit.getProfile()
	local attributes = profile and profile.Attributes or StatsDefinitions.defaultAttributes()
	local appearance, outfit = PlayerCard.ownLook(profile)
	return {
		name = Players.LocalPlayer.DisplayName,
		number = appearance.Number,
		color = NationData.toColor3(outfit.kit.shirt),
		card = StatsDefinitions.card(attributes),
	}
end

local function label(parent, x, y, w, h, props)
	props.Position = UDim2.fromScale(x, y)
	props.Size = UDim2.fromScale(w, h)
	props.Parent = parent
	return UIKit.text(props)
end

--[[
	PlayerCard.create(props) : props = propriétés du cadre (Position, Size, Parent...)
	Renvoie { frame, update(data), show(character, appearance?, outfit?), destroy() }
	data = { name, number, color, card = StatsDefinitions.card(...) }
]]
function PlayerCard.create(props)
	props.Name = "PlayerCard"
	props.BackgroundColor3 = C.Dark
	props.ClipsDescendants = true
	local frame = UIKit.create("Frame", props, { UIKit.create("UICorner", { CornerRadius = UDim.new(0.05, 0) }) })
	local stroke = UIKit.create("UIStroke", { Color = SILVER, Thickness = 3, Parent = frame })
	local top = UIKit.create("Frame", {
		Size = UDim2.fromScale(1, 0.6),
		BorderSizePixel = 0,
		BackgroundColor3 = C.Accent,
		Parent = frame,
	}, {
		UIKit.create("UICorner", { CornerRadius = UDim.new(0.08, 0) }),
		UIKit.create("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.1),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
	local number = label(frame, 0.5, 0.03, 0.46, 0.3, {
		Font = Enum.Font.GothamBlack,
		Text = "",
		TextTransparency = 0.8,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local viewport = UIKit.create("ViewportFrame", {
		Position = UDim2.fromScale(0.24, 0.03),
		Size = UDim2.fromScale(0.74, 0.56),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(180, 180, 190),
		LightColor = Color3.fromRGB(255, 255, 255),
		LightDirection = Vector3.new(0.5, -0.8, 1),
		Parent = frame,
	})
	local world = UIKit.create("WorldModel", { Parent = viewport })
	local camera = UIKit.create("Camera", { FieldOfView = 26, Parent = viewport })
	viewport.CurrentCamera = camera

	local overall = label(frame, 0.06, 0.04, 0.34, 0.17, {
		Font = Enum.Font.GothamBlack,
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local position = label(frame, 0.06, 0.21, 0.4, 0.05, {
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local name = label(frame, 0.05, 0.6, 0.9, 0.08, { Font = Enum.Font.GothamBlack, Text = "" })
	local line = UIKit.create("Frame", {
		Position = UDim2.fromScale(0.06, 0.695),
		Size = UDim2.fromScale(0.88, 0.006),
		BorderSizePixel = 0,
		BackgroundColor3 = SILVER,
		Parent = frame,
	})
	local cells = {}
	for index = 1, 6 do
		local x = 0.06 + ((index - 1) % 3) * 0.305
		local y = 0.725 + math.floor((index - 1) / 3) * 0.13
		local bar = UIKit.create("Frame", {
			Position = UDim2.fromScale(x, y + 0.087),
			Size = UDim2.fromScale(0.27, 0.014),
			BorderSizePixel = 0,
			BackgroundColor3 = C.CardLight,
			Parent = frame,
		})
		cells[index] = {
			value = label(frame, x, y, 0.14, 0.078, {
				Font = Enum.Font.GothamBlack,
				Text = "",
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			label = label(frame, x + 0.14, y + 0.022, 0.13, 0.042, {
				TextColor3 = C.Muted,
				Text = "",
				TextXAlignment = Enum.TextXAlignment.Right,
			}),
			fill = UIKit.create("Frame", {
				Size = UDim2.fromScale(0, 1),
				BorderSizePixel = 0,
				BackgroundColor3 = SILVER,
				Parent = bar,
			}),
		}
	end

	local self = { frame = frame }
	local model, joints = nil, {}
	local startedAt = os.clock()

	function self.update(data)
		local card = data.card
		local accent = PlayerCard.accent(card.overall)
		stroke.Color, line.BackgroundColor3 = accent, accent
		overall.TextColor3 = card.overall >= 85 and C.Gold or C.White
		overall.Text = tostring(card.overall)
		position.Text = card.position
		name.Text = data.name
		number.Text = data.number and tostring(data.number) or ""
		if data.color then
			top.BackgroundColor3 = data.color
		end
		for index, rating in card.ratings do
			local cell = cells[index]
			cell.value.Text = tostring(rating.value)
			cell.label.Text = rating.label
			cell.fill.BackgroundColor3 = accent
			cell.fill.Size = UDim2.fromScale(math.clamp((rating.value - 30) / 69, 0.03, 1), 1)
		end
	end

	-- Copie le personnage dans la carte. Avec une tenue : il l'enfile (menu) ; sinon il garde celle du match.
	function self.show(character, appearance, outfit)
		if model then
			model:Destroy()
			model = nil
		end
		table.clear(joints)
		local source = character and character:FindFirstChild("HumanoidRootPart")
		if not source then
			return
		end
		character.Archivable = true
		local clone = character:Clone()
		if not clone then
			return
		end
		for _, item in clone:GetDescendants() do
			if
				item:IsA("LuaSourceContainer")
				or item:IsA("BillboardGui")
				or item:IsA("Highlight")
				or item:IsA("Animator")
				or item:IsA("ForceField")
			then
				item:Destroy()
			end
		end
		clone:FindFirstChild("HumanoidRootPart").Anchored = true
		clone:PivotTo(CFrame.new())
		clone.Parent = world
		model = clone
		if appearance then
			local shirt = NationData.toColor3(outfit.kit.shirt)
			AppearanceBuilder.apply(clone, appearance, shirt, Players.LocalPlayer.DisplayName, outfit)
		end
		for _, jointName in BodyMotion.JointNames do
			local part = clone:FindFirstChild(BodyRig.Joints[jointName].part)
			local joint = part and part:FindFirstChild(jointName)
			if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
				joints[jointName] = joint
			end
		end
	end

	-- Le joueur local, avec sa tenue
	function self.showOwn()
		self.show(Players.LocalPlayer.Character, PlayerCard.ownLook())
	end

	local function onScreen()
		local item = frame
		while item and item:IsA("GuiObject") do
			if not item.Visible then
				return false
			end
			item = item.Parent
		end
		return true
	end
	local connection = RunService.RenderStepped:Connect(function()
		if not model or not onScreen() then
			return
		end
		local time = os.clock() - startedAt
		for jointName, movement in BodyMotion.standing(time, Poses.get("Vestiaire", time)) do
			if joints[jointName] then
				joints[jointName].Transform = movement
			end
		end
		-- La caméra glisse doucement autour du joueur, cadré en buste
		local angle = math.sin(time * 0.7) * 0.4
		camera.CFrame =
			CFrame.lookAt(Vector3.new(math.sin(angle) * 10, 1.6, -math.cos(angle) * 10), Vector3.new(0, 0.75, 0))
	end)
	function self.destroy()
		connection:Disconnect()
		frame:Destroy()
	end
	return self
end

return PlayerCard
