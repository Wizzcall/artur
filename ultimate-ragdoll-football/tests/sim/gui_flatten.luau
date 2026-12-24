-- Interface sur une pièce (visage, numéro, maillot) → formes simples à dessiner hors Studio
local function color(c)
	return { c.R, c.G, c.B }
end
-- Aplati en formes simples : centre, taille, rotation, arrondi, couleur, texte
return function(gui, w, h)
	local out = {}
	local function walk(node, x, y, nw, nh, z, clip, stops)
		for _, c in node:GetChildren() do
			if c:IsA("GuiObject") and c.Visible then
				local p, s, a = c.Position, c.Size, c.AnchorPoint
				local sx, sy = nw, nh
				if c.SizeConstraint and c.SizeConstraint.Name == "RelativeXX" then
					sy = nw
				end
				local cw, ch = s.X.Scale * sx + s.X.Offset, s.Y.Scale * sy + s.Y.Offset
				local cx = x + p.X.Scale * nw + p.X.Offset - a.X * cw
				local cy = y + p.Y.Scale * nh + p.Y.Offset - a.Y * ch
				local corner, stroke, gradient =
					c:FindFirstChildOfClass("UICorner"),
					c:FindFirstChildOfClass("UIStroke"),
					c:FindFirstChildOfClass("UIGradient")
				local order = z + c.ZIndex
				local colors = nil
				if gradient and not c:IsA("CanvasGroup") then
					colors = {}
					for _, k in gradient.Color.Keypoints do
						table.insert(colors, { k.Time, color(k.Value) })
					end
				end
				table.insert(out, {
					x = cx,
					y = cy,
					w = cw,
					h = ch,
					rot = c.Rotation,
					z = order,
					clip = clip,
					corner = corner and (corner.CornerRadius.Scale * math.min(cw, ch) + corner.CornerRadius.Offset)
						or 0,
					color = color(c.BackgroundColor3),
					alpha = 1 - c.BackgroundTransparency,
					colors = colors,
					stroke = stroke and { color(stroke.Color), stroke.Thickness } or nil,
					text = c:IsA("TextLabel") and c.Text or nil,
					tc = c:IsA("TextLabel") and color(c.TextColor3) or nil,
					sc = c:IsA("TextLabel") and color(c.TextStrokeColor3) or nil,
				})
				walk(c, cx, cy, cw, ch, order, c.ClipsDescendants and { cx, cy, cw, ch } or clip)
			end
		end
	end
	walk(gui, 0, 0, w, h, 0, gui.ClipsDescendants and { 0, 0, w, h } or nil)
	return { w = w, h = h, items = out }
end
