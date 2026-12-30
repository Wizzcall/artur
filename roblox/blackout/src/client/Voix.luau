-- La voix de la Veilleuse : paroles étranges, spatialisées sur sa tête, seulement quand elle est proche.
-- Synthèse vocale française de Roblox, ralentie et déformée ; un chuchotement prend le relais si elle est indisponible.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local SoundService = game:GetService("SoundService")
local Config = require(Shared:WaitForChild("Config"))

local Voix = {}
Voix.parler = function(_texte, _duree) end -- sous-titre, branché par Principal

local prochaine, derniere, enChasse = 0, nil, false
local murmure -- boucle de chuchotements attachée au corps
local chaine -- { entree = premier effet } : effets -> émetteur 3D
local cache, muetteJusqua = {}, 0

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

local function prononcer(tete, contenu, chasse)
	if os.clock() < muetteJusqua then
		return false
	end
	local ok, reussi = pcall(function()
		if not chaine or chaine.tete ~= tete then
			chaine = preparer(tete)
			cache = {}
		end
		local v = cache[contenu]
		if not v then
			v = creer("AudioTextToSpeech", { Text = contenu, VoiceId = Config.VoixMonstre, Volume = 3 }, tete)
			relier(v, chaine.entree)
			if v:LoadAsync() ~= Enum.AssetFetchStatus.Success then
				v:Destroy()
				return false
			end
			cache[contenu] = v
		end
		v.PlaybackSpeed = if chasse then 1.05 else 0.8
		v.TimePosition = 0
		v:Play()
		return true
	end)
	if not (ok and reussi) then
		muetteJusqua = os.clock() + 60 -- service saturé ou absent : on réessaie plus tard
	end
	return ok and reussi
end

local function choisir(liste)
	local i = math.random(#liste)
	if liste[i] == derniere then
		i = i % #liste + 1
	end
	derniere = liste[i]
	return derniere
end

-- Au moment où elle t'attrape : sa voix, énorme, dans ta tête (pas dans la pièce). Silencieuse si la synthèse est indisponible.
local menace -- { voix = { [texte] = lecteur } }
local function preparerMenace()
	if menace then
		return
	end
	local m = { voix = {} }
	menace = m
	local grave = creer("AudioPitchShifter", { Pitch = 0.58 }, SoundService)
	local sature = creer("AudioDistortion", { Level = 0.45 }, SoundService)
	local sortie = creer("AudioDeviceOutput", {}, SoundService)
	relier(grave, sature)
	relier(sature, sortie)
	for _, contenu in Config.ParolesCapture do
		local v = creer("AudioTextToSpeech", { Text = contenu, VoiceId = Config.VoixMonstre, Volume = 3, PlaybackSpeed = 0.85 }, SoundService)
		relier(v, grave)
		if v:LoadAsync() == Enum.AssetFetchStatus.Success then
			m.voix[contenu] = v
		end
	end
end
-- Chargée d'avance, dès la première poursuite : aucun retard le moment venu
function Voix.precharger()
	if not menace then
		task.spawn(pcall, preparerMenace)
	end
end
function Voix.menacer()
	if not menace then
		return
	end
	local prets = {}
	for _, v in menace.voix do
		table.insert(prets, v)
	end
	if #prets > 0 then
		local v = prets[math.random(#prets)]
		pcall(function()
			v.TimePosition = 0
			v:Play()
		end)
	end
end

-- Silence immédiat (le screamer a besoin d'un vrai blanc)
function Voix.taire()
	if murmure then
		murmure:Stop()
	end
	for _, v in cache do
		pcall(function()
			v:Pause()
		end)
	end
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
	if debutChasse then
		Voix.precharger()
	end
	local perdu = enChasse and not chasse and peur > 0.1 and not muet
	enChasse = chasse
	local function dire(contenu)
		Voix.parler(contenu, 3.2)
		task.spawn(prononcer, tete, contenu, chasse)
	end
	local function appeler()
		local nom = game:GetService("Players").LocalPlayer.DisplayName
		dire((string.gsub(choisir(Config.ParolesNom), "{nom}", function()
			return nom
		end)))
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
