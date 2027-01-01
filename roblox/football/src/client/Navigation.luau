-- Les menus à la manette : il y a toujours un bouton choisi, entouré de vert, et on passe de l'un à l'autre au stick.
local GuiService = game:GetService("GuiService")
local Style = require(script.Parent:WaitForChild("Style"))
local R = require(script.Parent:WaitForChild("Reglages"))
local N = {}
pcall(function()
	GuiService.AutoSelectGuiEnabled = false -- le bouton SELECT sert à ouvrir notre menu
end)
pcall(function()
	local c = Style.cadre(nil, { Name = "Choisi", Size = UDim2.new(1, 8, 1, 8), Position = UDim2.fromOffset(-4, -4), BackgroundTransparency = 1 })
	Style.arrondir(c)
	Style.contour(c, Style.Vif, 3)
	game:GetService("Players").LocalPlayer.PlayerGui.SelectionImageObject = c
end)
local function visible(o, racine)
	while o and o ~= racine do
		if o:IsA("GuiObject") and not o.Visible or o:IsA("ScreenGui") and not o.Enabled then
			return false
		end
		o = o.Parent
	end
	return o == racine and (not racine:IsA("GuiObject") or racine.Visible)
end
function N.choisi()
	return GuiService.SelectedObject
end
function N.lacher()
	if GuiService.SelectedObject then
		GuiService.SelectedObject = nil
	end
end
-- Un bouton de `racine` est choisi : le préféré s'il est là, sinon le premier visible
function N.tenir(racine, prefere)
	local s = GuiService.SelectedObject
	if s and visible(s, racine) then
		return
	end
	local premier = nil
	for _, o in racine:GetDescendants() do
		if o:IsA("GuiButton") and o.Selectable and visible(o, racine) then
			if o.Name == prefere then
				premier = o
				break
			end
			premier = premier or o
		end
	end
	GuiService.SelectedObject = premier
end
function N.active()
	return R.appareil == "manette"
end
return N
