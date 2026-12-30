-- Quatre langues. Le jeu est écrit en français : le français sert de clé vers les autres.
local Textes = require(script.Parent:WaitForChild("Textes"))

local Langue = {}
Langue.Ordre = { "fr", "en", "de", "es" }
Langue.Noms = { fr = "Français", en = "English", de = "Deutsch", es = "Español" }
Langue.actuelle = "fr"
local RANG = { en = 1, de = 2, es = 3 }

-- "fr-fr", "es_mx"... ; une langue inconnue joue en anglais
function Langue.depuisLocale(locale)
	local l = string.lower(string.sub(locale or "", 1, 2))
	return if l == "fr" or RANG[l] then l else "en"
end

-- Phrases à trous : « {1} pièces ». Les plus précises sont essayées d'abord.
local modeles = {}
for cle, versions in Textes.Mots do
	if string.find(cle, "{1}", 1, true) then
		local fixe = string.gsub(cle, "{%d}", "")
		local motif = string.gsub(cle, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
		motif = "^" .. string.gsub(motif, "{%d}", "(.-)") .. "$"
		table.insert(modeles, { motif, versions, #fixe })
	end
end
table.sort(modeles, function(a, b)
	return a[3] > b[3]
end)

local memoire, taille = {}, 0
function Langue.traduire(texte, langue)
	langue = langue or Langue.actuelle
	local rang = RANG[langue]
	if not rang or texte == "" then
		return texte
	end
	local direct = Textes.Mots[texte]
	if direct then
		return direct[rang]
	end
	local cle = langue .. texte
	if memoire[cle] then
		return memoire[cle]
	end
	local resultat = texte
	for _, m in modeles do
		local morceaux = { string.match(texte, m[1]) }
		if #morceaux > 0 then
			resultat = string.gsub(m[2][rang], "{(%d)}", function(i)
				local v = morceaux[tonumber(i)]
				return Langue.traduire(v, langue)
			end)
			break
		end
	end
	if taille > 600 then
		memoire, taille = {}, 0
	end
	memoire[cle] = resultat
	taille += 1
	return resultat
end

-- Passage enregistré d'une réplique : début, fin (nil si elle n'est pas enregistrée)
function Langue.clip(qui, texte, langue)
	local c = Textes.Clips[langue or Langue.actuelle][qui .. "|" .. texte]
	if c then
		return c[1], c[2]
	end
	return nil
end
function Langue.duree(qui, texte, langue)
	local a, b = Langue.clip(qui, texte, langue)
	return if a then b - a else 0
end
-- Carton de texte lu à voix haute : { texte, durée minimale, voix }
function Langue.dureeCarte(carte, langue)
	return math.max(carte[2], Langue.duree(carte[3] or "Toi", carte[1], langue) + 0.6)
end
function Langue.audio(langue)
	return Textes.Audio[langue or Langue.actuelle]
end

return Langue
