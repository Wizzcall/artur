-- Première image du jeu : l'affiche, pendant que la maison se charge.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")

local FOND, TITRE = "rbxassetid://111415975876011", "rbxassetid://70553912284238" -- les mêmes que dans Config.Affiche
local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
local function creer(classe, props, parent)
	local o = Instance.new(classe)
	for cle, valeur in props do
		o[cle] = valeur
	end
	o.Parent = parent
	return o
end
local gui = creer("ScreenGui", { Name = "Chargement", ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 100, ResetOnSpawn = false }, pg)
local noir = creer("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BorderSizePixel = 0 }, gui)
local fond = creer("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = FOND, ScaleType = Enum.ScaleType.Crop }, noir)
local titre = creer("ImageLabel", { Position = UDim2.fromScale(0.07, 0.07), Size = UDim2.fromScale(0.42, 0.42), BackgroundTransparency = 1, Image = TITRE, ScaleType = Enum.ScaleType.Fit }, noir)
local message = creer("TextLabel", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(0.94, 0.94), Size = UDim2.fromScale(0.4, 0.06), BackgroundTransparency = 1, Text = ({ fr = "Elle se réveille...", de = "Sie wacht auf ...", es = "Se está despertando..." })[string.sub(Players.LocalPlayer.LocaleId, 1, 2)] or "She is waking up...", Font = Enum.Font.SpecialElite, TextScaled = true, TextColor3 = Color3.fromRGB(226, 218, 200), TextStrokeTransparency = 0.4, TextXAlignment = Enum.TextXAlignment.Right }, noir)
ReplicatedFirst:RemoveDefaultLoadingScreen()
task.spawn(function()
	pcall(function()
		ContentProvider:PreloadAsync({ fond, titre })
	end)
end)
-- Lente avancée vers le monstre
TweenService:Create(fond, TweenInfo.new(14, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1.12, 1.12) }):Play()

local debut = os.clock()
repeat
	task.wait(0.1)
	local pret = game:IsLoaded() and pg:FindFirstChild("Blackout") ~= nil and workspace:GetAttribute("Pret") == true
until pret and os.clock() - debut > 3 or os.clock() - debut > 30 -- jamais bloqué
local info = TweenInfo.new(0.8)
TweenService:Create(noir, info, { BackgroundTransparency = 1 }):Play()
TweenService:Create(fond, info, { ImageTransparency = 1 }):Play()
TweenService:Create(titre, info, { ImageTransparency = 1 }):Play()
TweenService:Create(message, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
task.wait(0.9)
gui:Destroy()
