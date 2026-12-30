-- Traduit tout ce qui s'affiche : l'interface et les panneaux du décor. Le code, lui, n'écrit qu'en français.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Langue = require(Shared:WaitForChild("Langue"))

local Traduction = {}
local suivis = {} -- [étiquette] = { français, texte posé, taille d'origine }

local function ajuster(o, s)
	-- L'allemand est long : on réduit un peu la police plutôt que de couper
	task.defer(function()
		local essais = 0
		while o.Parent and suivis[o] == s and o.Text == s[2] and o.TextFits == false and essais < 8 do
			essais += 1
			o.TextSize = math.max(8, math.floor(o.TextSize * 0.93))
			task.wait()
		end
	end)
end
local function appliquer(o, s)
	local t = Langue.traduire(s[1])
	s[2] = t
	if s[3] then
		o.TextSize, s[3] = s[3], nil
	end
	if o.Text ~= t then
		o.Text = t
	end
	if t ~= s[1] and not o.TextScaled and o.AutomaticSize ~= Enum.AutomaticSize.XY then
		s[3] = o.TextSize
		ajuster(o, s)
	end
end
local function suivre(o)
	if suivis[o] or not (o:IsA("TextLabel") or o:IsA("TextButton")) then
		return
	end
	local s = { o.Text, o.Text }
	suivis[o] = s
	o:GetPropertyChangedSignal("Text"):Connect(function()
		if o.Text ~= s[2] then -- le jeu vient d'écrire autre chose
			s[1] = o.Text
			appliquer(o, s)
		end
	end)
	o.Destroying:Connect(function()
		suivis[o] = nil
	end)
	if s[1] ~= "" then
		appliquer(o, s)
	end
end

function Traduction.choisir(langue)
	Langue.actuelle = langue
	for o, s in suivis do
		appliquer(o, s)
	end
end

function Traduction.demarrer()
	for _, lieu in { Players.LocalPlayer:WaitForChild("PlayerGui"), workspace } do
		lieu.DescendantAdded:Connect(suivre)
		for _, o in lieu:GetDescendants() do
			suivre(o)
		end
	end
end

return Traduction
