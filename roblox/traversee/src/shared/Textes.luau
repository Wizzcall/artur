-- { français, anglais, allemand, espagnol }
local Mots = {
	Attente = { "La manche commence bientôt", "Round starting soon", "Runde beginnt bald", "La ronda empieza pronto" },
	Foret = { "La forêt du lac", "Lake forest", "Wald am See", "El bosque del lago" },
	Montagne = { "La montagne enneigée", "Snowy mountain", "Verschneiter Berg", "La montaña nevada" },
	Ville = { "Le centre-ville", "Downtown", "Innenstadt", "El centro" },
	Tirage = { "Qui va attraper ?", "Who will be the catcher?", "Wer wird Fänger?", "¿Quién atrapa?" },
	Designe = { "%s attrape !", "%s is the catcher!", "%s ist der Fänger!", "¡%s atrapa!" },
	TonRoleCoureur = { "COURS JUSQU'À LA LIGNE !", "RUN TO THE LINE!", "LAUF ZUR LINIE!", "¡CORRE HASTA LA LÍNEA!" },
	TonRoleChasseur = { "C'EST TOI QUI ATTRAPES !", "YOU ARE THE CATCHER!", "DU BIST DER FÄNGER!", "¡TÚ ATRAPAS!" },
	AideCoureur = { "Passe la ligne d'arrivée sans te faire toucher.", "Cross the finish line without being touched.", "Erreiche die Ziellinie, ohne berührt zu werden.", "Cruza la meta sin que te toquen." },
	AideChasseur = { "Touche les autres avant qu'ils passent la ligne.", "Touch the others before they cross the line.", "Berühre die anderen, bevor sie die Linie erreichen.", "Toca a los demás antes de que crucen la línea." },
	Courez = { "PARTEZ !", "GO!", "LOS!", "¡YA!" },
	Traversee = { "TRAVERSÉE %s", "CROSSING %s", "RUNDE %s", "CRUCE %s" },
	Demi = { "Demi-tour ! La ligne est de l'autre côté.", "Turn around! The line is on the other side.", "Umdrehen! Die Linie ist auf der anderen Seite.", "¡Media vuelta! La línea está al otro lado." },
	Derniere = { "Dernière traversée !", "Last crossing!", "Letzte Runde!", "¡Último cruce!" },
	Sauve = { "ARRIVÉ !", "YOU MADE IT!", "GESCHAFFT!", "¡LLEGASTE!" },
	Attrape = { "TOUCHÉ !", "TAGGED!", "GEFANGEN!", "¡TE TOCARON!" },
	AideAttrape = { "Maintenant, aide à attraper les autres.", "Now help catch the others.", "Hilf jetzt, die anderen zu fangen.", "Ahora ayuda a atrapar a los demás." },
	Touche = { "%s touché !", "You tagged %s!", "%s gefangen!", "¡Tocaste a %s!" },
	Dernier = { "PLUS QUE TOI !", "ONLY YOU LEFT!", "NUR NOCH DU!", "¡SOLO QUEDAS TÚ!" },
	GagneCoureurs = { "LES COUREURS GAGNENT !", "RUNNERS WIN!", "DIE LÄUFER GEWINNEN!", "¡GANAN LOS CORREDORES!" },
	GagneChasseurs = { "TOUT LE MONDE EST ATTRAPÉ !", "EVERYONE GOT TAGGED!", "ALLE SIND GEFANGEN!", "¡TODOS ATRAPADOS!" },
	Survivants = { "Bravo à %s", "Well done %s", "Bravo, %s", "Bien hecho, %s" },
	Boutique = { "Boutique", "Shop", "Shop", "Tienda" },
	Pieces = { "%s pièces", "%s coins", "%s Münzen", "%s monedas" },
	Equiper = { "Porter", "Wear", "Tragen", "Usar" },
	Equipee = { "Portée", "Worn", "Getragen", "En uso" },
	Esquive = { "ESQUIVE", "DODGE", "AUSWEICHEN", "ESQUIVA" },
	Bond = { "BOND", "LEAP", "SPRUNG", "SALTO" },
	Lune = { "Traînée de lune", "Moon trail", "Mondspur", "Estela lunar" },
	Carotte = { "Traînée carotte", "Carrot trail", "Karottenspur", "Estela zanahoria" },
	Fraise = { "Traînée fraise", "Strawberry trail", "Erdbeerspur", "Estela fresa" },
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
