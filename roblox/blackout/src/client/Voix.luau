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
	enChasse = chasse
	if muet or peur <= 0.3 or (t < prochaine and not debutChasse) then
		return
	end
	prochaine = t + (if chasse then math.random(5, 8) else math.random(9, 16))
	local contenu = choisir(if chasse then Config.ParolesChasse else Config.Paroles)
	Voix.parler(contenu, 3.2)
	task.spawn(prononcer, tete, contenu, chasse)
end

return Voix
