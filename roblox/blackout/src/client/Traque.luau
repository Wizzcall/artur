-- Tout ce qu'on entend d'elle : pas, râle, grognements, et la musique qui monte quand elle te poursuit.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(script.Parent:WaitForChild("Sons"))

local Traque = {}
local emis, corpsActuel = {}, nil -- sons attachés à son corps : on sait d'où elle vient
local foulee, prochainGrogne, dernierSursaut, enChasse, pied = 0, 0, -math.huge, false, 1
local PORTEE = { Pas = 52, Pas2 = 52, Rale = 44, Grogne = 80, Grogne2 = 80, Siffle = 60 }
local SOURCE = { Pas = "Chute", Pas2 = "Chute", Rale = "Souffle", Grogne = "Grogne", Grogne2 = "Grogne2", Siffle = "Siffle" }

local function preparer(corps)
	corpsActuel, emis = corps, {}
	for nom, source in SOURCE do
		local s = Instance.new("Sound")
		s.Name = nom
		s.SoundId = "rbxassetid://" .. Config.Sons[source]
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = 8
		s.RollOffMaxDistance = PORTEE[nom]
		s.Looped = nom == "Rale"
		s.Volume = 0
		s.Parent = corps
		emis[nom] = s
	end
end
local function emettre(nom, volume, vitesse)
	local s = emis[nom]
	s.Volume = Sons.niveau(SOURCE[nom], volume)
	s.PlaybackSpeed = vitesse
	s.TimePosition = if SOURCE[nom] == "Chute" then 0.07 elseif nom == "Siffle" then 0.35 else 0 -- saute le blanc du début
	s:Play()
end

-- Coupe net (le screamer a besoin d'un vrai silence)
function Traque.taire()
	for _, s in emis do
		s.Volume = 0
		s:Stop()
	end
	enChasse = false
end

-- `avance` : distance parcourue depuis la dernière image ; `peur` : 0 (loin) à 1 (contre toi)
function Traque.actualiser(corps, dt, t, avance, peur, chasse, muet)
	if corps and corps ~= corpsActuel then
		preparer(corps)
	end
	local actif = corps ~= nil and not muet
	if actif then
		foulee = if avance > 5 then 0 else foulee + avance
		if foulee > (if chasse then 3.9 else 4.6) then -- en chasse, les pas se resserrent et martèlent le plancher
			foulee = 0
			pied = 3 - pied
			emettre(if pied == 1 then "Pas" else "Pas2", if chasse then 1.7 else 0.9, (if chasse then 0.9 else 0.72) + math.random() * 0.14)
		end
		local rale = emis.Rale
		local voulu = if peur > 0.15 then Sons.niveau("Souffle", if chasse then 1.5 else 0.8) else 0
		rale.Volume += (voulu - rale.Volume) * math.min(1, dt * 3)
		rale.PlaybackSpeed = if chasse then 1.35 else 0.85
		if voulu > 0 and not rale.IsPlaying then
			rale:Play()
		elseif voulu == 0 and rale.Volume < 0.02 and rale.IsPlaying then
			rale:Stop()
		end

		if chasse and not enChasse then
			emettre("Grogne", 1.3, 0.8)
			prochainGrogne = t + 3
			if t - dernierSursaut > 14 then -- pas à chaque fois qu'elle te perd une seconde de vue
				dernierSursaut = t
				Sons.jouer("Sursaut", 0.9)
			end
		elseif t > prochainGrogne and peur > 0.12 then
			prochainGrogne = t + (if chasse then 2.6 + math.random() * 2 else 8 + math.random() * 8)
			local choix = ({ "Grogne", "Grogne2", "Siffle" })[math.random(3)]
			emettre(choix, if chasse then 1.2 else 0.45, (if chasse then 0.85 else 0.65) + math.random() * 0.2)
		end
	else
		Traque.taire()
	end
	enChasse = actif and chasse

	-- Elle rôde : nappe sourde. Elle te course : percussions, plus fortes et plus rapides à chaque mètre perdu.
	Sons.boucle("Approche", if enChasse or not actif or peur < 0.25 then 0 else 0.25 + peur * 0.7, dt)
	local musique = Sons.boucle("Poursuite", if enChasse then 0.7 + peur * 0.6 else 0, dt * (if enChasse then 3 else 1))
	musique.PlaybackSpeed = 1 + peur * 0.14
end

return Traque
