-- { français, anglais, allemand, espagnol }
local Mots = {
	Attente = { "La manche commence bientôt", "Round starting soon", "Runde beginnt bald", "La ronda empieza pronto" },
	MotCoureurs = { "COUREURS", "RUNNERS", "LÄUFER", "CORREDORES" },
	MotChasseurs = { "ATTRAPEURS", "CATCHERS", "FÄNGER", "ATRAPAN" },
	OntPasse = { "ONT PASSÉ LA LIGNE", "MADE IT ACROSS", "HABEN ES GESCHAFFT", "CRUZARON LA LÍNEA" },
	Meilleurs = { "MEILLEURS ATTRAPEURS", "TOP CATCHERS", "BESTE FÄNGER", "MEJORES ATRAPANDO" },
	TuGagnes = { "+ %s pièces", "+ %s coins", "+ %s Münzen", "+ %s monedas" },
	Vote = { "Vote pour la prochaine carte", "Vote for the next map", "Stimme für die nächste Karte", "Vota el próximo mapa" },
	Village = { "Village de Noël", "Christmas village", "Weihnachtsdorf", "Pueblo navideño" },
	PoleNord = { "Pôle Nord", "North Pole", "Nordpol", "Polo Norte" },
	Cadeaux = { "Montagne de cadeaux", "Gift mountain", "Geschenkeberg", "Montaña de regalos" },
	SucreOrge = { "Sucre d'orge", "Candy canes", "Zuckerstangen", "Bastones de caramelo" },
	Sapins = { "Nuit des sapins", "Pine tree night", "Tannennacht", "Noche de abetos" },
	Toits = { "Toits enneigés", "Snowy rooftops", "Verschneite Dächer", "Tejados nevados" },
	Choix = { "%s doit choisir…", "%s must choose…", "%s muss wählen…", "%s debe elegir…" },
	ATonTour = { "HÉROS OU POULET ?", "HERO OR CHICKEN?", "HELD ODER HUHN?", "¿HÉROE O GALLINA?" },
	Heros = { "HÉROS", "HERO", "HELD", "HÉROE" },
	Poulet = { "POULET", "CHICKEN", "HUHN", "GALLINA" },
	AideHeros = { "Tu traverses seul.\n+30 pièces si tu passes !", "You cross alone.\n+30 coins if you make it!", "Du läufst allein.\n+30 Münzen bei Erfolg!", "Cruzas solo.\n¡+30 monedas si pasas!" },
	AidePoulet = { "Tout le monde part\nen même temps.", "Everyone goes\nat the same time.", "Alle laufen\ngleichzeitig.", "Todos salen\na la vez." },
	EstHeros = { "%s EST UN HÉROS !", "%s IS A HERO!", "%s IST EIN HELD!", "¡%s ES UN HÉROE!" },
	EstPoulet = { "%s EST UN POULET !", "%s IS A CHICKEN!", "%s IST EIN HUHN!", "¡%s ES UNA GALLINA!" },
	SeulFace = { "Seul face à ceux qui attrapent.", "Alone against the catchers.", "Allein gegen die Fänger.", "Solo contra los que atrapan." },
	EnMemeTemps = { "Tout le monde part en même temps !", "Everyone goes at the same time!", "Alle laufen gleichzeitig!", "¡Todos salen a la vez!" },
	HerosPasse = { "LE HÉROS EST PASSÉ !", "THE HERO MADE IT!", "DER HELD HAT ES GESCHAFFT!", "¡EL HÉROE PASÓ!" },
	HerosPris = { "LE HÉROS EST TOMBÉ !", "THE HERO IS DOWN!", "DER HELD IST GEFANGEN!", "¡EL HÉROE CAYÓ!" },
	AVous = { "Maintenant, tous les autres !", "Now, everyone else!", "Jetzt alle anderen!", "¡Ahora, todos los demás!" },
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
