-- Dessine une récompense de niveau : crédits, crampons, tir, dribble ou célébration.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local T = require(Shared:WaitForChild("Textes"))
local Config = require(Shared:WaitForChild("Config"))
local Images = require(Shared:WaitForChild("Images"))
local Style = require(script.Parent:WaitForChild("Style"))
local Lots = {}
local GENRES = { Crampons = "CRAMPONS", Effet = "TIR", Drib = "DRIBBLE", Joie = "CÉLÉBRATION" }
function Lots.mots(lot) -- rend le nom et le genre
	if not lot.id then
		return lot.pieces .. "", T("CRÉDITS")
	end
	return Style.majuscules(T(Config.article(lot.rayon, lot.id).nom)), T(GENRES[lot.rayon])
end
function Lots.couleur(lot)
	local a = lot.id and Config.article(lot.rayon, lot.id)
	return if a and a.c then a.c[2] elseif lot.id then Style.Cyan else Style.Or
end
-- `t` : taille de l'image, centrée sur `position`
function Lots.image(parent, lot, position, t, z)
	if lot.rayon == "Crampons" then
		local a = Config.article("Crampons", lot.id)
		return Style.creer("ImageLabel", { Name = "Image", AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(t * 1.55, t * 1.21), BackgroundTransparency = 1, Image = "rbxassetid://" .. Images.CrampAtlas, ImageRectSize = Vector2.new(256, 200), ImageRectOffset = Vector2.new(a.n % 4 * 256, a.n // 4 * 200), ZIndex = z or 2 }, parent)
	end
	local i = Style.icone(parent, if lot.rayon == "Effet" then "Tir" elseif lot.rayon == "Joie" then "Coupe" elseif lot.rayon then "Dribble" else "Piece", { Name = "Image", Position = position, Size = UDim2.fromOffset(t, t), ImageColor3 = Lots.couleur(lot), ZIndex = z or 2 })
	if lot.rayon == "Drib" then
		Style.changerGeste(i, lot.id)
		i.ImageColor3 = Style.Blanc
	end
	return i
end
return Lots
