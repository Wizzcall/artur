-- L'année en grands chiffres lumineux.
-- L'année fêtée : celle qui arrive en fin d'année, celle qui commence ensuite
local date = os.date("*t")
local ANNEE = tostring(if date.month >= 11 then date.year + 1 else date.year)
local CHIFFRES = {
	["0"] = "111101101101111", ["1"] = "010110010010111", ["2"] = "111001111100111", ["3"] = "111001111001111", ["4"] = "101101111001001",
	["5"] = "111100111001111", ["6"] = "111100111101111", ["7"] = "111001001001001", ["8"] = "111101111101111", ["9"] = "111101111001111",
}
-- Grands chiffres lumineux ; `base` : milieu du bas, lisible depuis -Z local
local function ecrire(parent, base, mot, t, couleur, matiere, epaisseur)
	for k = 1, #mot do
		local motif = CHIFFRES[string.sub(mot, k, k)]
		for ligne = 0, 4 do
			for col = 0, 2 do
				if string.sub(motif, ligne * 3 + col + 1, ligne * 3 + col + 1) == "1" then
					local x = ((#mot * 4 - 1) / 2 - (k - 1) * 4 - col - 0.5) * t
					local p = Instance.new("Part")
					p.Anchored, p.CanCollide, p.CastShadow = true, false, false
					p.Size, p.CFrame, p.Color, p.Material = Vector3.new(t, t, t) * (epaisseur or 1), base * CFrame.new(x, (4.5 - ligne) * t, 0), couleur, matiere
					p.Parent = parent
				end
			end
		end
	end
end
return { annee = ANNEE, ecrire = ecrire }
