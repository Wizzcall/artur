--[[
	Tutorial (LocalScript) — StarterGui/TutorialUI (ScreenGui, ResetOnSpawn = false)/Tutorial
	Tutoriel des nouveaux joueurs (première entrée sur le terrain, aucun match joué) :
	  1. se déplacer   2. sprinter   3. frapper le ballon   4. tacler ou plonger   5. ouvrir le menu
	Chaque étape est validée automatiquement en observant le jeu (pas de bouton "suivant").
	Textes adaptés au clavier, à la manette et au tactile. Bouton PASSER.
	Terminé → +150 crédits une seule fois (vérifié par le serveur).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Config = require(Modules:WaitForChild("Config"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local UIKit = require(Modules:WaitForChild("UIKit"))

local player = Players.LocalPlayer
local screenGui = script.Parent
local C = UIKit.Colors

local function device()
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return "Touch"
	elseif UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then
		return "Gamepad"
	end
	return "Keyboard"
end

local TEXTS = {
	Keyboard = {
		"Déplace-toi avec Z Q S D (ou W A S D) et oriente la caméra avec la souris.",
		"Maintiens MAJ en courant pour sprinter. Surveille ta jauge d'endurance.",
		"Cours vers le ballon, MAINTIENS le clic gauche pour charger, puis RELÂCHE pour tirer. (E = passe)",
		"Appuie sur F pour un tacle glissé, ou Q pour plonger comme un gardien.",
		"Appuie sur M pour ouvrir le MENU : personnage, modes de jeu, boutique, classements.",
	},
	Gamepad = {
		"Déplace-toi avec le stick gauche, oriente la caméra avec le stick droit.",
		"Appuie sur L3 pour activer le sprint. Surveille ta jauge d'endurance.",
		"Cours vers le ballon, MAINTIENS R2 pour charger, puis relâche pour tirer. (X = passe)",
		"Appuie sur B pour un tacle glissé, ou Y pour plonger.",
		"Ouvre le MENU avec le bouton MENU en haut à gauche.",
	},
	Touch = {
		"Déplace-toi avec le joystick à gauche, glisse le doigt pour tourner la caméra.",
		"Touche SPRINT pour courir plus vite. Surveille ta jauge d'endurance.",
		"Va au ballon, MAINTIENS le bouton TIR pour charger, puis relâche. (PASSE = passe)",
		"Touche TACLE pour un tacle glissé, ou PLONGER pour plonger.",
		"Touche MENU en haut à gauche : personnage, modes de jeu, boutique, classements.",
	},
}
local TITLES = { "SE DÉPLACER", "SPRINTER", "FRAPPER", "TACLER / PLONGER", "LE MENU" }
local STEP_COUNT = #TITLES

---------------------------------------------------------------- Interface

local root = UIKit.makeRoot(screenGui)
local card = UIKit.create("Frame", {
	Name = "TutorialCard",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 170),
	Size = UDim2.fromOffset(560, 118),
	BackgroundColor3 = C.Dark,
	BackgroundTransparency = 0.08,
	Visible = false,
	Parent = root,
}, { UIKit.corner(14), UIKit.create("UIStroke", { Color = C.Gold, Transparency = 0.3, Thickness = 2 }) })
local stepLabel = UIKit.text({
	Position = UDim2.fromOffset(16, 10),
	Size = UDim2.new(1, -140, 0, 22),
	TextColor3 = C.Gold,
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = card,
})
local bodyLabel = UIKit.text({
	Position = UDim2.fromOffset(16, 38),
	Size = UDim2.new(1, -32, 0, 44),
	Font = Enum.Font.GothamMedium,
	TextWrapped = true,
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Parent = card,
})
local progressBack = UIKit.create("Frame", {
	Position = UDim2.new(0, 16, 1, -22),
	Size = UDim2.new(1, -32, 0, 8),
	BackgroundColor3 = C.CardLight,
	Parent = card,
}, { UIKit.corner(4) })
local progressFill = UIKit.create("Frame", {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = C.Gold,
	BorderSizePixel = 0,
	Parent = progressBack,
}, { UIKit.corner(4) })
local skipButton = UIKit.button({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 8),
	Size = UDim2.fromOffset(110, 28),
	Text = "PASSER",
	Parent = card,
})

---------------------------------------------------------------- Déroulement

local active = false
local step = 0
local stepProgress = 0 -- 0 → 1 pour les étapes à durée (déplacement, sprint)
local connections = {}

local function disconnectAll()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

local function finish(skipped)
	if not active then
		return
	end
	active = false
	disconnectAll()
	Remotes.CompleteTutorial:FireServer(skipped)
	if skipped then
		card.Visible = false
		return
	end
	stepLabel.Text = "TUTORIEL TERMINÉ !"
	bodyLabel.Text = string.format("Bravo ! +%d crédits pour la BOUTIQUE. Bon match !", Config.Tutorial.RewardCredits)
	progressFill.Size = UDim2.fromScale(1, 1)
	skipButton.Visible = false
	task.delay(5, function()
		card.Visible = false
	end)
end

local function showStep(index)
	step = index
	stepProgress = 0
	if step > STEP_COUNT then
		finish(false)
		return
	end
	stepLabel.Text = string.format("TUTORIEL %d/%d · %s", step, STEP_COUNT, TITLES[step])
	bodyLabel.Text = TEXTS[device()][step]
	progressFill.Size = UDim2.fromScale((step - 1) / STEP_COUNT, 1)
	card.Position = UDim2.new(0.5, 0, 0, 150)
	TweenService:Create(card, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0, 170) })
		:Play()
end

local function getBall()
	local folder = workspace:FindFirstChild("Football")
	return folder and folder:FindFirstChild("Ball")
end

local function start()
	if active then
		return
	end
	active = true
	card.Visible = true
	skipButton.Visible = true
	showStep(1)

	-- Étapes 1 et 2 : observées en continu ; étape 3 : frappe du ballon à proximité
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt)
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not humanoid or not root then
				return
			end
			if step == 1 and humanoid.MoveDirection.Magnitude > 0.1 then
				stepProgress += dt / 2
			elseif step == 2 and player:GetAttribute("Sprinting") == true then
				stepProgress += dt / 1.2
			elseif step == 3 then
				local ball = getBall()
				if
					ball
					and (ball.Position - root.Position).Magnitude < 14
					and ball.AssemblyLinearVelocity.Magnitude > 45
				then
					stepProgress = 1
				end
			end
			if step <= 3 then
				progressFill.Size = UDim2.fromScale((step - 1 + math.clamp(stepProgress, 0, 1)) / STEP_COUNT, 1)
				if stepProgress >= 1 then
					showStep(step + 1)
				end
			end
		end)
	)

	-- Étape 4 : le personnage passe en ragdoll (tacle ou plongeon)
	local function watchCharacter(character)
		table.insert(
			connections,
			character:GetAttributeChangedSignal("Ragdolled"):Connect(function()
				if step == 4 and character:GetAttribute("Ragdolled") == true then
					task.delay(1, function()
						if active and step == 4 then
							showStep(5)
						end
					end)
				end
			end)
		)
	end
	if player.Character then
		watchCharacter(player.Character)
	end
	table.insert(connections, player.CharacterAdded:Connect(watchCharacter))

	-- Étape 5 : le menu principal s'ouvre (le joueur reste "en jeu" mais l'overlay apparaît)
	local menuGui = player:WaitForChild("PlayerGui"):WaitForChild("MainMenu", 10)
	local overlay = menuGui and menuGui:FindFirstChild("Overlay", true)
	if overlay then
		table.insert(
			connections,
			overlay:GetPropertyChangedSignal("Visible"):Connect(function()
				if step == 5 and overlay.Visible then
					finish(false)
				end
			end)
		)
	end
end

skipButton.Activated:Connect(function()
	finish(true)
end)

-- Démarrage : profil chargé, tutoriel jamais fait, aucun match joué, et le joueur est entré sur le terrain
local function shouldStart()
	local profile = UIKit.getProfile()
	return profile ~= nil
		and profile.TutorialDone == false
		and (profile.Stats and profile.Stats.Matches or 0) == 0
		and player:GetAttribute("InGame") == true
end

local function tryStart()
	if not active and shouldStart() then
		task.delay(2, function()
			if shouldStart() then
				start()
			end
		end)
	end
end
player:GetAttributeChangedSignal("InGame"):Connect(tryStart)
UIKit.onProfile(tryStart)

Remotes.MatchNotify.OnClientEvent:Connect(function(eventName)
	if eventName == "TutorialReward" then
		Remotes.ProfileRequest:FireServer()
	end
end)
