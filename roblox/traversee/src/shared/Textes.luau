-- { français, anglais, allemand, espagnol }
local Mots = {
	Attente = { "La manche commence bientôt", "Round starting soon", "Runde beginnt bald", "La ronda empieza pronto" },
	TonRoleCoureur = { "TU ES COUREUR", "YOU ARE A RUNNER", "DU BIST LÄUFER", "ERES CORREDOR" },
	TonRoleLapin = { "TU ES LE LAPIN", "YOU ARE THE RABBIT", "DU BIST DER HASE", "ERES EL CONEJO" },
	AideCoureur = { "Traverse le champ. Ne te fais pas toucher.", "Cross the field. Don't get touched.", "Überquere das Feld. Lass dich nicht berühren.", "Cruza el campo. Que no te toquen." },
	AideLapin = { "Touche les coureurs avant qu'ils traversent.", "Touch the runners before they cross.", "Berühre die Läufer, bevor sie drüben sind.", "Toca a los corredores antes de que crucen." },
	Courez = { "COUREZ !", "RUN!", "LAUFT!", "¡CORRED!" },
	Traversee = { "TRAVERSÉE %s", "CROSSING %s", "ÜBERQUERUNG %s", "CRUCE %s" },
	Brume = { "Le brouillard se lève...", "The fog is rising...", "Der Nebel steigt auf...", "La niebla se levanta..." },
	Noir = { "Mamie a éteint la lumière.", "Granny turned off the light.", "Oma hat das Licht gelöscht.", "La abuela apagó la luz." },
	Sauve = { "À L'ABRI !", "SAFE!", "IN SICHERHEIT!", "¡A SALVO!" },
	Attrape = { "TU DEVIENS UN LAPIN", "YOU TURN INTO A RABBIT", "DU WIRST ZUM HASEN", "TE CONVIERTES EN CONEJO" },
	Touche = { "%s attrapé !", "Caught %s!", "%s gefangen!", "¡%s atrapado!" },
	Dernier = { "DERNIER SURVIVANT", "LAST SURVIVOR", "LETZTER ÜBERLEBENDER", "ÚLTIMO SUPERVIVIENTE" },
	GagneCoureurs = { "LES COUREURS ONT SURVÉCU", "THE RUNNERS SURVIVED", "DIE LÄUFER HABEN ÜBERLEBT", "LOS CORREDORES SOBREVIVEN" },
	GagneLapins = { "LES LAPINS ONT EU TOUT LE MONDE", "THE RABBITS GOT EVERYONE", "DIE HASEN HABEN ALLE ERWISCHT", "LOS CONEJOS ATRAPARON A TODOS" },
	Survivants = { "Survivants : %s", "Survivors: %s", "Überlebende: %s", "Supervivientes: %s" },
	Boutique = { "Boutique", "Shop", "Shop", "Tienda" },
	Pieces = { "%s pièces", "%s coins", "%s Münzen", "%s monedas" },
	Equiper = { "Porter", "Wear", "Tragen", "Usar" },
	Equipee = { "Portée", "Worn", "Getragen", "En uso" },
	Esquive = { "ESQUIVE", "DODGE", "AUSWEICHEN", "ESQUIVA" },
	Bond = { "BOND", "LEAP", "SPRUNG", "SALTO" },
	Lune = { "Traînée de lune", "Moon trail", "Mondspur", "Estela lunar" },
	Carotte = { "Traînée carotte", "Carrot trail", "Karottenspur", "Estela zanahoria" },
	Sang = { "Traînée rouge", "Red trail", "Rote Spur", "Estela roja" },
	Toxique = { "Traînée toxique", "Toxic trail", "Giftspur", "Estela tóxica" },
	Or = { "Traînée en or", "Gold trail", "Goldspur", "Estela dorada" },
	Arc = { "Traînée arc-en-ciel", "Rainbow trail", "Regenbogenspur", "Estela arcoíris" },
}
local Textes = { Mots = Mots, Langue = 1 }
local ORDRE = { fr = 1, en = 2, de = 3, es = 4 }
function Textes.depuisLocale(locale)
	return ORDRE[string.sub(string.lower(locale or "en"), 1, 2)] or 2
end
function Textes.lire(cle, valeur)
	local t = Mots[cle][Textes.Langue]
	return if valeur ~= nil then (string.gsub(t, "%%s", function() return tostring(valeur) end)) else t
end
return Textes
