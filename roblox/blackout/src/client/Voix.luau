-- La voix de la Veilleuse : paroles étranges, spatialisées sur sa tête, seulement quand elle est proche.
-- Français : répliques enregistrées (voir outils/voix.py), aucun délai, aucune limite.
-- Autres langues (Textes.Audio à 0) et phrases avec le nom du joueur : synthèse vocale de Roblox, préchargée.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local SoundService = game:GetService("SoundService")
local Config = require(Shared:WaitForChild("Config"))
local Textes = require(Shared:WaitForChild("Textes"))
local Langue = require(Shared:WaitForChild("Langue"))
local Sons = require(script.Parent:WaitForChild("Sons"))
local ContentProvider = game:GetService("ContentProvider")

local Voix = {}
Voix.parler = function(_texte, _duree) return true end -- sous-titre, branché par Principal ; faux si un dialogue est en cours

local prochaine, derniere, enChasse = 0, nil, false
local murmure -- boucle de chuchotements attachée au corps
local chaine -- { entree = premier effet } : effets -> émetteur 3D
local muetteJusqua = 0

local function creer(classe, props, parent)
	local o = Instance.new(classe)
	for cle, valeur in props do
		o[cle] = valeur
	end
	o.Parent = parent
	return o
end
local function relier(a, b)
	creer("Wire", { SourceInstance = a, TargetInstance = b }, b)
end

local function preparer(tete)
	local oreille = creer("AudioListener", {}, workspace.CurrentCamera)
	local sortie = creer("AudioDeviceOutput", {}, SoundService)
	relier(oreille, sortie)
	local grave = creer("AudioPitchShifter", { Pitch = 0.72 }, tete)
	local echo = creer("AudioReverb", {}, tete)
	local emetteur = creer("AudioEmitter", {}, tete)
	relier(grave, echo)
	relier(echo, emetteur)
	return { entree = grave, tete = tete }
end

------------------------------------------------ répliques enregistrées
local canaux = {} -- recit : dans la tête du joueur ; monstre : sur la tête de la Veilleuse
local function canal(nom, parent)
	local s = canaux[nom]
	if not s or s.Parent ~= parent then
		s = creer("Sound", { Name = "Voix_" .. nom, SoundId = "", PlaybackRegionsEnabled = true, RollOffMode = Enum.RollOffMode.InverseTapered, RollOffMinDistance = 14, RollOffMaxDistance = 70 }, parent)
		canaux[nom] = s
	end
	local id = "rbxassetid://" .. Langue.audio()
	if s.SoundId ~= id then
		s:Stop()
		s.SoundId = id
	end
	return s
end
local numeros = {}
local function lire(s, qui, texte, volume, vitesse)
	local debut, fin = Langue.clip(qui, texte)
	if not debut then
		return 0
	end
	local n = (numeros[s] or 0) + 1
	numeros[s] = n
	s.Volume, s.PlaybackSpeed = volume, vitesse or 1
	s.PlaybackRegion = NumberRange.new(debut, fin)
	local duree = (fin - debut) / (vitesse or 1)
	task.spawn(function()
		local limite = os.clock() + 2.5
		while not s.IsLoaded and os.clock() < limite do -- connexion lente : la position ne tient qu'une fois le son chargé
			task.wait(0.05)
		end
		if numeros[s] ~= n then
			return
		end
		s.TimePosition = debut
		s:Play()
		task.wait(duree + 0.12)
		if numeros[s] == n then -- la phrase suivante du fichier ne doit jamais déborder
			s:Stop()
		end
	end)
	return duree
end
------------------------------------------------ synthèse vocale de Roblox
-- Limite de Roblox : 1 + 6 demandes par minute et par joueur. Tout est gardé en mémoire et préparé d'avance.
local cache, demandes, sortieRecit = {}, {}, nil
local function recentes()
	while demandes[1] and os.clock() - demandes[1] > 60 do
		table.remove(demandes, 1)
	end
	return #demandes
end
local function cleSynthese(qui, contenu, lieu)
	return Langue.actuelle .. "|" .. lieu .. "|" .. qui .. "|" .. contenu
end
-- `tete` : la voix sort du monstre ; sinon elle est dans la tête du joueur. Attend la fin du chargement.
local function synthese(qui, contenu, tete)
	local cle = cleSynthese(qui, contenu, if tete then "monstre" else "recit")
	local v = cache[cle]
	if v and v.Parent and (not tete or v.Parent == tete) and v.IsLoaded then
		return v
	end
	if os.clock() < muetteJusqua then
		return nil
	end
	local ok, voix = pcall(function()
		local cible
		if tete then
			if not chaine or chaine.tete ~= tete then
				chaine = preparer(tete)
			end
			cible = chaine.entree
		else
			sortieRecit = sortieRecit or creer("AudioDeviceOutput", { Name = "SortieRecit" }, SoundService)
			cible = sortieRecit
		end
		local timbre = Config.Timbres[qui] or Config.Timbres.Toi
		local n = creer("AudioTextToSpeech", {
			AutoLocalize = false,
			Text = string.gsub(contenu, "%s+", " "),
			VoiceId = (if qui == "Toi" then Config.VoixToi else Config.VoixMonstre)[Langue.actuelle],
			Volume = if tete then 3 else 2,
			Pitch = if tete then 0 else timbre[1], -- le monstre a déjà sa chaîne d'effets
			Speed = timbre[2],
		}, tete or SoundService)
		relier(n, cible)
		table.insert(demandes, os.clock())
		if n:LoadAsync() ~= Enum.AssetFetchStatus.Success then
			n:Destroy()
			return nil
		end
		if v then
			v:Destroy()
		end
		cache[cle] = n
		return n
	end)
	if not ok or not voix then
		muetteJusqua = os.clock() + 12 -- service saturé ou absent : on réessaie un peu plus tard
		return nil
	end
	return voix
end
local function arreterSynthese()
	for _, v in cache do
		pcall(v.Pause, v)
	end
end
local function jouerSynthese(v)
	arreterSynthese()
	pcall(function()
		v.TimePosition = 0
		v:Play()
	end)
end
-- Prépare les répliques dans l'ordre de l'histoire : les premières tout de suite, puis une toutes les quinze secondes
local tour = 0
local function preparerSynthese()
	tour += 1
	local moi, langue = tour, Langue.actuelle
	task.spawn(function()
		local liste = {}
		for i = 1, 3 do
			table.insert(liste, Textes.Repliques[i])
		end
		for _, texte in Config.ParolesCapture do
			table.insert(liste, "La Veilleuse|" .. texte)
		end
		for i = 4, #Textes.Repliques do
			local texte = string.match(Textes.Repliques[i], "|(.*)$")
			if not (table.find(Config.Paroles, texte) or table.find(Config.ParolesChasse, texte) or table.find(Config.ParolesCapture, texte)) then
				table.insert(liste, Textes.Repliques[i])
			end
		end
		for i, cle in liste do
			local qui, texte = string.match(cle, "^(.-)|(.*)$")
			while tour == moi and (recentes() >= 4 or os.clock() < muetteJusqua) do
				task.wait(1)
			end
			if tour ~= moi or Langue.actuelle ~= langue then
				return
			end
			synthese(qui, Langue.traduire(texte))
			if i > 5 then
				task.wait(15)
			end
		end
	end)
end

-- Le fichier de la langue est chargé d'avance, pendant le menu
function Voix.precharger()
	tour += 1 -- une autre langue a été choisie : on arrête de préparer la précédente
	if Langue.audio() == 0 then
		preparerSynthese()
		return
	end
	local s = canal("recit", SoundService)
	task.spawn(pcall, function()
		ContentProvider:PreloadAsync({ s })
	end)
end
-- Une réplique de l'histoire
local numeroRecit = 0
function Voix.dire(qui, texte)
	if Langue.audio() == 0 then
		local d, debut = Langue.duree(qui, texte), os.clock()
		numeroRecit += 1
		local n = numeroRecit
		task.spawn(function()
			local v = synthese(qui, Langue.traduire(texte))
			if v and n == numeroRecit and os.clock() - debut < 3 then -- trop tard : la phrase n'est plus à l'écran
				jouerSynthese(v)
				Sons.discret(math.max(d, v.TimeLength))
			end
		end)
		return d
	end
	local d = lire(canal("recit", SoundService), qui, texte, if qui == "La Veilleuse" then 2 else 1.6)
	Sons.discret(d)
	return d
end

local function choisir(liste)
	local i = math.random(#liste)
	if liste[i] == derniere then
		i = i % #liste + 1
	end
	derniere = liste[i]
	return derniere
end

-- Au moment où elle t'attrape : sa voix, énorme, dans ta tête (pas dans la pièce). Renvoie la durée de la phrase.
function Voix.menacer()
	local texte = choisir(Config.ParolesCapture)
	if Langue.audio() == 0 then -- seulement si elle est déjà prête : le cri n'attend pas
		local v = cache[cleSynthese("La Veilleuse", Langue.traduire(texte), "recit")]
		if v then
			numeroRecit += 1
			jouerSynthese(v)
		end
		return Langue.duree("La Veilleuse", texte)
	end
	return lire(canal("recit", SoundService), "La Veilleuse", texte, 3.2, 0.96)
end

-- Silence immédiat (le screamer a besoin d'un vrai blanc)
function Voix.taire()
	if murmure then
		murmure:Stop()
	end
	for _, s in canaux do
		numeros[s] = (numeros[s] or 0) + 1
		s:Stop()
	end
	numeroRecit += 1
	arreterSynthese()
end

-- `peur` : 0 (loin) à 1 (contre toi)
function Voix.actualiser(monstre, t, peur, chasse, muet)
	local corps = monstre and monstre:FindFirstChild("Corps")
	local tete = monstre and monstre:FindFirstChild("Tete")
	if not corps or not tete then
		return
	end
	if not murmure then
		murmure = creer("Sound", { SoundId = "rbxassetid://" .. Config.Sons.Chuchotement, Looped = true, Volume = 0, PlaybackSpeed = 0.78, RollOffMode = Enum.RollOffMode.InverseTapered, RollOffMinDistance = 7, RollOffMaxDistance = 46 }, corps)
		creer("ReverbSoundEffect", { DecayTime = 2.4, WetLevel = -2 }, murmure)
	end
	local proche = peur > 0.3 and not muet
	murmure.Volume = if proche then 0.6 + peur * 1.4 else 0
	if proche and not murmure.IsPlaying then
		murmure:Play()
	elseif not proche and murmure.IsPlaying then
		murmure:Stop()
	end
	local debutChasse = chasse and not enChasse
	local perdu = enChasse and not chasse and peur > 0.1 and not muet
	enChasse = chasse
	local function dire(contenu)
		if Voix.parler(contenu, math.max(3.2, Langue.duree("La Veilleuse", contenu) + 0.3)) then
			if Langue.audio() == 0 then
				if recentes() < 5 or cache[cleSynthese("La Veilleuse", Langue.traduire(contenu), "monstre")] then -- on garde de la place pour l'histoire
					task.spawn(function()
						local v = synthese("La Veilleuse", Langue.traduire(contenu), tete)
						if v then
							jouerSynthese(v)
						end
					end)
				end
				return
			end
			lire(canal("monstre", tete), "La Veilleuse", contenu, 3, if chasse then 1.12 else 1)
		end
	end
	local function appeler()
		local p = Config.ParolesNom[math.random(#Config.ParolesNom)]
		local nom = game:GetService("Players").LocalPlayer.DisplayName
		local contenu = string.gsub(p[1], "{nom}", function()
			return nom
		end)
		task.spawn(function()
			local v = synthese("La Veilleuse", Langue.traduire(contenu), tete)
			if not v then -- sans synthèse, elle le dit sans ton nom
				dire(p[2])
			elseif Voix.parler(contenu, 3.6) then
				jouerSynthese(v)
			end
		end)
	end
	if perdu then -- elle vient de perdre ta trace : elle t'appelle par ton nom
		prochaine = t + math.random(8, 12)
		appeler()
		return
	end
	if muet or peur <= 0.3 or (t < prochaine and not debutChasse) then
		return
	end
	prochaine = t + (if chasse then math.random(5, 8) else math.random(9, 16))
	if not chasse and math.random() < 0.3 then
		appeler()
	else
		dire(choisir(if chasse then Config.ParolesChasse else Config.Paroles))
	end
end

return Voix
