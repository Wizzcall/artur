-- Les mots du jeu. T("phrase française") rend la phrase dans la langue choisie ; on peut changer de langue en pleine partie.
local Langues = script.Parent:WaitForChild("Langues")
local DICOS = { fr = {}, en = require(Langues:WaitForChild("en")), de = require(Langues:WaitForChild("de")), es = require(Langues:WaitForChild("es")) }
local T = { langue = "en", Liste = { { "fr", "FRANÇAIS" }, { "en", "ENGLISH" }, { "de", "DEUTSCH" }, { "es", "ESPAÑOL" } } }
local dico = DICOS.en
local origine = {} -- phrase affichée -> phrase française
local suites = {}
local function dire(cle)
	local r = dico[cle] or cle
	if DICOS.en[cle] then
		origine[r] = cle
	end
	return r
end
function T.deviner() -- la langue de l'appareil ; l'anglais pour toutes les autres
	local l = "en"
	pcall(function()
		l = string.sub(string.lower(game:GetService("Players").LocalPlayer.LocaleId), 1, 2)
	end)
	return if DICOS[l] then l else "en"
end
-- Un texte fixe se souvient de sa phrase d'origine
function T.marquer(o)
	local cle = origine[o.Text]
	if cle then
		o:SetAttribute("Cle", cle)
	end
end
function T.rang(n) -- 1er, 2e...
	local fin = if T.langue == "fr" then (if n == 1 then "er" else "e") elseif T.langue == "en" then (if n % 100 // 10 == 1 then "th" else ({ "st", "nd", "rd" })[n % 10] or "th") elseif T.langue == "es" then ".º" else "."
	return n .. fin
end
function T.quand(f) -- ce qui se compose de plusieurs mots se réécrit tout seul
	table.insert(suites, f)
end
function T.changer(l, racine)
	if not DICOS[l] or l == T.langue then
		return
	end
	local aFaire = {}
	for _, o in racine:GetDescendants() do
		if o:IsA("TextLabel") or o:IsA("TextButton") then
			local cle = o:GetAttribute("Cle")
			if not cle or dire(cle) ~= o.Text then
				cle = origine[o.Text]
			end
			if cle then
				table.insert(aFaire, { o, cle })
			end
		end
	end
	T.langue, dico = l, DICOS[l]
	table.clear(origine)
	for _, x in aFaire do
		x[1].Text = dire(x[2])
	end
	for _, f in suites do
		f()
	end
end
T.langue = T.deviner()
dico = DICOS[T.langue]
return setmetatable(T, { __call = function(_, cle)
	return dire(cle)
end })
