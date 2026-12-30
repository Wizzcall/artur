-- Écran de chargement : l'affiche du jeu, une barre, puis un fondu dès que la partie est prête.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local moi = game:GetService("Players").LocalPlayer
local AFFICHE = "rbxassetid://134198431119287"
local PATIENCE = 20 -- jamais bloqué plus longtemps, même si une image ne vient pas

local function creer(classe, props, parent)
	local o = Instance.new(classe)
	for cle, v in props do
		o[cle] = v
	end
	o.Parent = parent
	return o
end
local gui = creer("ScreenGui", { Name = "Chargement", IgnoreGuiInset = true, DisplayOrder = 100, ResetOnSpawn = false }, moi:WaitForChild("PlayerGui"))
local fond = creer("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(24, 26, 52), BorderSizePixel = 0 }, gui)
local affiche = creer("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.04, 1.04), BackgroundTransparency = 1, Image = AFFICHE, ScaleType = Enum.ScaleType.Crop }, fond)
local ombre = creer("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.3), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, fond)
creer("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0.15) }, ombre)
local rail = creer("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -34), Size = UDim2.new(0.5, 0, 0, 10), BackgroundColor3 = Color3.fromRGB(14, 18, 34), BorderSizePixel = 0 }, fond)
creer("UICorner", { CornerRadius = UDim.new(1, 0) }, rail)
creer("UIStroke", { Color = Color3.fromRGB(255, 206, 104), Thickness = 1.5 }, rail)
local barre = creer("Frame", { Size = UDim2.fromScale(0.04, 1), BackgroundColor3 = Color3.fromRGB(255, 206, 104), BorderSizePixel = 0 }, rail)
creer("UICorner", { CornerRadius = UDim.new(1, 0) }, barre)
ReplicatedFirst:RemoveDefaultLoadingScreen()

local function avancer(part, duree)
	TweenService:Create(barre, TweenInfo.new(duree, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(part, 1) }):Play()
end
TweenService:Create(affiche, TweenInfo.new(PATIENCE, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1.16, 1.16) }):Play() -- lent zoom
avancer(0.7, 5)
local debut = os.clock()
task.spawn(function()
	ContentProvider:PreloadAsync({ affiche })
end)
local function attendre(pret)
	while not pret() and os.clock() - debut < PATIENCE do
		task.wait(0.1)
	end
end
attendre(function()
	return game:IsLoaded()
end)
attendre(function()
	return gui.Parent:FindFirstChild("Traversee") ~= nil and os.clock() - debut > 2.5
end)
avancer(1, 0.35)
task.wait(0.4)
TweenService:Create(fond, TweenInfo.new(0.6), { GroupTransparency = 1 }):Play()
task.wait(0.65)
gui:Destroy()
