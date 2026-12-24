--[[
	Dessine l'interface simulée en HTML (approximation : positions, tailles, textes, couleurs) pour la relire
	sans Studio. Usage : lune run tests/sim/ui_dump.luau <sortie.html> <panneau> [préparation]
]]
local fs = require("@lune/fs")
local Sim = require("./roblox")
local args = require("@lune/process").args
Sim.start({ studio = true })
Sim.run(0.5)
Sim.field = Sim.module("Config").Field
local player = Sim.addPlayer(-1, "Testeur")
local client = Sim.startClient(player)
Sim.run(2)
local remotes = Sim.services.ReplicatedStorage.RemoteEvents
local Data = Sim.module("DataManager")
local modules = Sim.services.ReplicatedStorage.Modules
local UIKit = client.env.require(modules.UIKit)

local SETUPS = {}
function SETUPS.career()
	remotes.CareerAction:FireServer("Create", "FRA", "TVAL")
	Sim.run(1)
	remotes.CareerAction:FireServer("Play", "Simulate")
end
function SETUPS.transfers()
	SETUPS.career()
	Data.update(player, function(d)
		d.Career.Phase, d.Career.Notes = "transfers", { 8.4, 8.6 }
		Sim.module("CareerDefinitions").openTransfers(d.Career, Sim.server.env.Random.new(3))
	end)
end
function SETUPS.event()
	SETUPS.career()
	Data.update(player, function(d)
		d.Career.Event = 3
	end)
end
local extra = fs.isFile("tests/sim/ui_setups.luau") and require("./ui_setups") or nil
if extra then
	extra(SETUPS, Sim, player, remotes, Data)
end
if args[3] and SETUPS[args[3]] then
	SETUPS[args[3]]()
end
Sim.run(1.5)
if args[2] and args[2] ~= "-" then
	UIKit.open(args[2])
end
Sim.run(1.5)

local out = {}
local function css(c)
	return string.format("rgb(%d,%d,%d)", c.R * 255 + 0.5, c.G * 255 + 0.5, c.B * 255 + 0.5)
end
local function escape(s)
	return (string.gsub(string.gsub(string.gsub(s, "&", "&amp;"), "<", "&lt;"), "\n", "<br>"))
end
local function child(instance, class)
	return instance:FindFirstChildOfClass(class)
end
local overflow = {}
local draw
-- Largeur approchée d'un élément à largeur automatique (texte, ou rangée de textes)
local function autoWidth(c)
	local padding = child(c, "UIPadding")
	local width = padding and padding.PaddingLeft.Offset + padding.PaddingRight.Offset or 0
	if c:IsA("TextLabel") then
		return width + utf8.len(c.Text) * c.TextSize * 0.47
	end
	local layout, count = child(c, "UIListLayout"), 0
	for _, item in c:GetChildren() do
		if item:IsA("GuiObject") and item.Visible then
			width += math.max(autoWidth(item), item.Size.X.Offset)
			count += 1
		end
	end
	return width + math.max(0, count - 1) * (layout and layout.Padding.Offset or 0)
end
local function children(instance, x, y, w, h, scale)
	local padding = child(instance, "UIPadding")
	if padding then
		local l = padding.PaddingLeft.Offset * scale
		local t = padding.PaddingTop.Offset * scale
		w -= l + padding.PaddingRight.Offset * scale
		h -= t + padding.PaddingBottom.Offset * scale
		x, y = x + l, y + t
	end
	local list = {}
	for index, c in instance:GetChildren() do
		if c:IsA("GuiObject") and c.Visible then
			table.insert(list, { c = c, index = index })
		end
	end
	local layout, grid = child(instance, "UIListLayout"), child(instance, "UIGridLayout")
	if layout or grid then
		table.sort(list, function(a, b)
			if a.c.LayoutOrder ~= b.c.LayoutOrder then
				return a.c.LayoutOrder < b.c.LayoutOrder
			end
			return a.index < b.index
		end)
	end
	local cx, cy = 0, 0
	if layout and layout.VerticalAlignment and layout.VerticalAlignment.Name == "Bottom" then
		cy = h + layout.Padding.Offset * scale
		for _, item in list do
			cy -= (item.c.Size.Y.Offset + layout.Padding.Offset) * scale
		end
	end
	for _, item in list do
		local c = item.c
		local size = grid and grid.CellSize or c.Size
		local cw = size.X.Scale * w + size.X.Offset * scale
		local ch = size.Y.Scale * h + size.Y.Offset * scale
		if c.AutomaticSize and c.AutomaticSize.Name == "X" then
			cw = math.max(cw, autoWidth(c) * scale)
		end
		local px, py
		if grid then
			local gx = grid.CellPadding.X.Offset * scale + grid.CellPadding.X.Scale * w
			local gy = grid.CellPadding.Y.Offset * scale + grid.CellPadding.Y.Scale * h
			if cx > 0 and cx + cw > w + 0.5 then
				cx, cy = 0, cy + ch + gy
			end
			px, py = x + cx, y + cy
			cx += cw + gx
		elseif layout then
			local gap = layout.Padding.Offset * scale
			px, py = x + cx, y + cy
			if layout.HorizontalAlignment and layout.HorizontalAlignment.Name == "Right" then
				px = x + w - cw
			end
			if layout.VerticalAlignment and layout.VerticalAlignment.Name == "Center" then
				py = y + (h - ch) / 2
			end
			if layout.FillDirection and layout.FillDirection.Name == "Horizontal" then
				cx += cw + gap
			else
				cy += ch + gap
			end
		else
			local p, a = c.Position, c.AnchorPoint
			px = x + p.X.Scale * w + p.X.Offset * scale - a.X * cw
			py = y + p.Y.Scale * h + p.Y.Offset * scale - a.Y * ch
		end
		if
			(px + cw > x + w + 3 or px < x - 60 or py + ch > y + h + 3)
			and not instance:IsA("ScrollingFrame")
			and not instance:IsA("ScreenGui")
			and w < 1270
		then
			table.insert(overflow, c:GetFullName() .. " " .. (c:IsA("TextLabel") and c.Text or ""))
		end
		draw(c, px, py, cw, ch, scale)
	end
end
function draw(g, x, y, w, h, scale)
	local s = child(g, "UIScale")
	if s then
		scale *= s.Scale
	end
	local style = string.format("left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx;", x, y, w, h)
	if g.BackgroundTransparency < 1 then
		style ..= "background:" .. css(g.BackgroundColor3) .. ";opacity:" .. (1 - g.BackgroundTransparency) .. ";"
	end
	local corner = child(g, "UICorner")
	if corner then
		style ..= "border-radius:" .. math.min(
			corner.CornerRadius.Scale * math.min(w, h) + corner.CornerRadius.Offset * scale,
			w / 2,
			h / 2
		) .. "px" .. ";"
	end
	local gradient = child(g, "UIGradient")
	if gradient and gradient.Rotation == 90 and g.Name ~= "Banner" and g.BackgroundTransparency < 1 then
		style ..= "-webkit-mask-image:linear-gradient(#000e,#0000);"
	end
	table.insert(out, '<div style="' .. style .. '"></div>')
	-- CARD_IMG=<image> : personnage à montrer dans les cadres 3D
	local image = g:IsA("ViewportFrame") and require("@lune/process").env.CARD_IMG
	if image then
		table.insert(
			out,
			string.format(
				'<img src="%s" style="position:absolute;left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx">',
				image,
				x,
				y,
				w,
				h
			)
		)
	end
	if (g:IsA("TextLabel") or g:IsA("TextButton") or g:IsA("TextBox")) and g.Text ~= "" then
		local p = child(g, "UIPadding")
		local l = p and p.PaddingLeft.Offset * scale or 0
		local innerH = h - (p and (p.PaddingTop.Offset + p.PaddingBottom.Offset) * scale or 0)
		local innerW = w - l - (p and p.PaddingRight.Offset * scale or 0)
		local align = string.lower(g.TextXAlignment and g.TextXAlignment.Name or "Center")
		local size = g.TextSize * scale
		local title = g.Font.Name == "GothamBlack" or g.Font.Name == "Oswald"
		if g.TextScaled then
			local limit = child(g, "UITextSizeConstraint")
			size = math.min(innerH * 0.86, innerW / math.max(utf8.len(g.Text) * (title and 0.44 or 0.58), 1))
			size = math.min(size, limit and limit.MaxTextSize * scale or math.huge)
		end
		local top = y + (p and p.PaddingTop.Offset * scale or 0)
		local vertical = g.TextYAlignment and g.TextYAlignment.Name == "Top" and "flex-start" or "center"
		table.insert(
			out,
			string.format(
				'<div style="left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx;display:flex;align-items:%s;justify-content:%s;text-align:%s;font-size:%.1fpx;color:%s;%s"><span>%s</span></div>',
				x + l,
				top,
				innerW,
				innerH,
				vertical,
				align == "left" and "flex-start" or align == "right" and "flex-end" or "center",
				align,
				size,
				css(g.TextColor3)
					.. (title and ";font-family:Titre" or "")
					.. ";opacity:"
					.. 1 - (g.TextTransparency or 0),
				g.TextWrapped and "" or "white-space:nowrap;",
				escape(g.Text)
			)
		)
	end
	local clip = g:IsA("ScrollingFrame") or g.ClipsDescendants
	if clip then
		table.insert(
			out,
			string.format('<div style="left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx;overflow:hidden">', x, y, w, h)
		)
		children(g, 0, 0, w - (g:IsA("ScrollingFrame") and 6 or 0), h, scale)
		table.insert(out, "</div>")
	else
		children(g, x, y, w, h, scale)
	end
end
local guis = {}
for _, gui in player.PlayerGui:GetChildren() do
	if gui:IsA("ScreenGui") then
		table.insert(guis, gui)
	end
end
table.sort(guis, function(a, b)
	return a.DisplayOrder < b.DisplayOrder
end)
for _, gui in guis do
	if gui.Enabled then
		children(gui, 0, 0, 1280, 720, 1)
	end
end
fs.writeFile(
	args[1],
	'<!doctype html><meta charset="utf-8"><style>'
		.. (require("@lune/process").env.UI_CSS or "")
		.. "body{margin:0;background:#35506a;width:1280px;height:720px;overflow:hidden;position:relative;font-family:Texte,Arial,sans-serif;font-weight:700}div{position:absolute;box-sizing:border-box}</style>"
		.. table.concat(out, "\n")
)
for _, line in overflow do
	print("déborde : " .. line)
end
for _, line in Sim.problems() do
	print(line)
end
