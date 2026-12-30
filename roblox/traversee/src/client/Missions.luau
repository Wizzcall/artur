-- Panneau des missions du jour, au lobby : on touche une mission réussie pour prendre sa récompense.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Textes = require(Shared:WaitForChild("Textes"))
local Style = require(script.Parent:WaitForChild("Style"))
local moi = Players.LocalPlayer
local T, creer, texte = Textes.lire, Style.creer, Style.texte
local GAUCHE = Enum.TextXAlignment.Left
local VERT = Color3.fromRGB(64, 176, 96)
local Missions = {}

local parId = {}
for _, m in Config.Missions do
	parId[m.id] = m
end

-- `demander(i)` : réclame la mission i ; `reussie()` : une mission vient d'être terminée
function Missions.creer(gui, demander, reussie)
	local f = creer("Frame", { Name = "Missions", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 14), Size = UDim2.fromOffset(226, 158), BackgroundColor3 = Style.Encre, BorderSizePixel = 0, Visible = false }, gui)
	Style.arrondir(f, 12)
	Style.matiere(f, "Panneau", nil, 0.18)
	Style.metal(texte(f, { Name = "Titre", Position = UDim2.fromOffset(14, 7), Size = UDim2.new(1, -28, 0, 18), TextSize = 14, FontFace = Style.Titre, TextXAlignment = GAUCHE, Text = T("Missions") }))
	local rangs, avant = {}, {}
	for i = 1, 3 do
		local b = creer("TextButton", { Name = "Mission" .. i, Position = UDim2.fromOffset(10, 28 + (i - 1) * 36), Size = UDim2.new(1, -20, 0, 32), Text = "", AutoButtonColor = true, BackgroundColor3 = Color3.fromRGB(34, 38, 50), BorderSizePixel = 0 }, f)
		Style.arrondir(b, 7)
		local nom = texte(b, { Name = "Nom", Position = UDim2.fromOffset(9, 3), Size = UDim2.new(1, -74, 0, 14), TextSize = 11, FontFace = Style.Titre, TextXAlignment = GAUCHE, TextTruncate = Enum.TextTruncate.AtEnd })
		local rail = creer("Frame", { Name = "Rail", Position = UDim2.fromOffset(9, 20), Size = UDim2.new(1, -110, 0, 7), BackgroundColor3 = Color3.fromRGB(12, 14, 22), BorderSizePixel = 0 }, b)
		Style.arrondir(rail, "rond")
		local plein = creer("Frame", { Name = "Plein", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Style.Or, BorderSizePixel = 0 }, rail)
		Style.arrondir(plein, "rond")
		local compte = texte(b, { Name = "Compte", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -64, 0, 17), Size = UDim2.fromOffset(34, 13), TextSize = 10, TextColor3 = Style.Gris })
		local prix = texte(b, { Name = "Prix", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(54, 24), TextSize = 13, FontFace = Style.Titre, TextColor3 = Style.Or, TextScaled = false })
		b.Activated:Connect(function()
			demander(i)
		end)
		rangs[i] = { b = b, nom = nom, plein = plein, compte = compte, prix = prix }
	end
	texte(f, { Name = "Prime", Position = UDim2.fromOffset(14, 137), Size = UDim2.new(1, -28, 0, 13), TextSize = 10, TextColor3 = Color3.fromRGB(214, 160, 255), Text = T("PrimeMissions", Config.PrimeMissions) })
	local function actualiser()
		for i, mot in string.split(moi:GetAttribute("Missions") or "", ",") do
			local id, faits, pris = table.unpack(string.split(mot, ":"))
			local m, r = parId[id], rangs[i]
			if m and r then
				local n = tonumber(faits) or 0
				local prete = n >= m.but and pris == "0"
				r.nom.Text, r.compte.Text = T("M" .. id), n .. "/" .. m.but
				r.plein.Size = UDim2.fromScale(n / m.but, 1)
				r.plein.BackgroundColor3 = if n >= m.but then VERT else Style.Or
				r.prix.Text = if pris == "1" then "✓" elseif prete then T("Reclamer") else "+" .. m.prix
				r.prix.TextSize = if prete then 9 else 13
				r.prix.TextColor3 = if pris == "1" then VERT elseif prete then Style.Ivoire else Style.Or
				r.b.BackgroundColor3 = if prete then Color3.fromRGB(30, 120, 62) else Color3.fromRGB(34, 38, 50)
				if prete and avant[i] == id .. "0" then
					reussie()
				end
				avant[i] = id .. (if n >= m.but then 1 else 0)
			end
		end
	end
	moi.AttributeChanged:Connect(function(nom)
		if nom == nil or nom == "Missions" then
			actualiser()
		end
	end)
	actualiser()
	Missions.panneau = f
end
return Missions
