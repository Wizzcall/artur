-- Tout ce qu'on entend d'elle : pas, râle, grognements, et la musique qui monte quand elle te poursuit.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(script.Parent:WaitForChild("Sons"))

local Traque = {}
Traque.phase = 0 -- avance des jambes : chaque pied touche le sol pile quand on l'entend
Traque.choc = 0 -- secousse du dernier pas (0 à 1), lue par la caméra
local emis, etouffes, corpsActuel = {}, {}, nil -- sons attachés à son corps : on sait d'où elle vient
local prochainGrogne, dernierSursaut, enChasse, pied = 0, -math.huge, false, 1
local prochaineEcoute, mur = 0, 0 -- mur : 0 elle est dans la pièce, 1 un mur ou un plancher vous sépare
local filtre
local PORTEE = { Pas = 56, Pas2 = 56, Bois = 60, Bois2 = 60, Rale = 44, Grogne = 80, Grogne2 = 80, Siffle = 60, Bave = 40 }
local SOURCE = { Pas = "Chute", Pas2 = "Chute", Bois = "Pas", Bois2 = "Pas", Rale = "Souffle", Grogne = "Grogne", Grogne2 = "Grogne2", Siffle = "Siffle", Bave = "Goutte" }
local PORTEE_CHASSE = 95 -- quand elle court, toute la maison l'entend

local function preparer(corps)
	corpsActuel, emis, etouffes = corps, {}, {}
	for nom, source in SOURCE do
		local s = Instance.new("Sound")
		s.Name = nom
		s.SoundId = "rbxassetid://" .. Config.Sons[source]
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = 8
		s.RollOffMaxDistance = PORTEE[nom]
		s.Looped = nom == "Rale"
		s.Volume = 0
		local e = Instance.new("EqualizerSoundEffect")
		e.LowGain, e.MidGain, e.HighGain = 0, 0, 0
		e.Parent = s
		s.Parent = corps
		emis[nom], etouffes[nom] = s, e
	end
end
local function emettre(nom, volume, vitesse)
	local s = emis[nom]
	s.Volume = Sons.niveau(SOURCE[nom], volume)
	s.PlaybackSpeed = vitesse
	s.TimePosition = if SOURCE[nom] == "Chute" then 0.07 elseif nom == "Bave" then 0.28 elseif nom == "Siffle" then 0.35 else 0 -- saute le blanc du début
	s:Play()
end

-- Derrière un mur, ses pas deviennent sourds ; dès qu'elle entre dans ta pièce, ils claquent
local function ecouterMurs(corps, t, dt)
	if t >= prochaineEcoute then
		prochaineEcoute = t + 0.2
		local maison = workspace:FindFirstChild("Maison")
		local murs = maison and maison:FindFirstChild("Murs")
		if murs then
			if not filtre then
				filtre = RaycastParams.new()
				filtre.FilterType = Enum.RaycastFilterType.Include
				filtre.FilterDescendantsInstances = { murs }
			end
			local oeil = workspace.CurrentCamera.CFrame.Position
			mur = if workspace:Raycast(oeil, corps.CFrame.Position + Vector3.new(0, 2, 0) - oeil, filtre) then 1 else 0
		end
	end
	for _, e in etouffes do
		e.HighGain += (-22 * mur - e.HighGain) * math.min(1, dt * 9)
		e.MidGain += (-5 * mur - e.MidGain) * math.min(1, dt * 9)
	end
end

-- Sa bave s'écrase au sol
function Traque.eclabousser()
	if emis.Bave then
		emettre("Bave", 1.6, 0.6 + math.random() * 0.25)
	end
end

-- Coupe net (le screamer a besoin d'un vrai silence)
function Traque.taire()
	for _, s in emis do
		s.Volume = 0
		s:Stop()
	end
	enChasse, Traque.choc = false, 0
end

-- `avance` : distance parcourue depuis la dernière image ; `peur` : 0 (loin) à 1 (contre toi)
function Traque.actualiser(corps, dt, t, avance, peur, chasse, muet)
	if corps and corps ~= corpsActuel then
		preparer(corps)
	end
	local actif = corps ~= nil and not muet
	if actif then
		ecouterMurs(corps, t, dt)
		-- Un pas tous les 3,9 studs en chasse : plus elle va vite, plus ils se resserrent
		local avant = math.floor(Traque.phase / math.pi + 0.5)
		if avance < 5 then
			Traque.phase += avance / (if chasse then 3.9 else 4.6) * math.pi
		end
		if math.floor(Traque.phase / math.pi + 0.5) > avant then
			pied = 3 - pied
			local suffixe = if pied == 1 then "" else "2"
			for _, nom in { "Pas", "Pas2", "Bois", "Bois2" } do
				emis[nom].RollOffMaxDistance = if chasse then PORTEE_CHASSE else PORTEE[nom]
			end
			-- Un pied plus lourd que l'autre : elle boite, on la reconnaît dans le noir
			local lourd = if pied == 1 then 1 else 0.8
			emettre("Pas" .. suffixe, (if chasse then 2.6 else 0.9) * lourd, (if chasse then 0.86 else 0.7) + (1 - lourd) * 0.5 + math.random() * 0.08)
			if chasse or math.random() < 0.4 then -- le plancher souffre sous son poids
				emettre("Bois" .. suffixe, if chasse then 0.75 else 0.4, (if chasse then 1.15 else 0.75) + math.random() * 0.25)
			end
			Traque.choc = math.max(Traque.choc, peur * peur * (if chasse then 1 else 0.35) * lourd)
		end
		local rale = emis.Rale
		local voulu = if peur > 0.15 then Sons.niveau("Souffle", if chasse then 1.5 + peur else 0.8) else 0
		rale.Volume += (voulu - rale.Volume) * math.min(1, dt * 3)
		rale.PlaybackSpeed = if chasse then 1.3 + peur * 0.35 else 0.85
		if voulu > 0 and not rale.IsPlaying then
			rale:Play()
		elseif voulu == 0 and rale.Volume < 0.02 and rale.IsPlaying then
			rale:Stop()
		end

		if chasse and not enChasse then
			emettre("Grogne", 1.8, 0.72)
			prochainGrogne = t + 3
			if t - dernierSursaut > 14 then -- pas à chaque fois qu'elle te perd une seconde de vue
				dernierSursaut = t
				Sons.jouer("Sursaut", 1.5)
				Sons.jouer("CriFond", 0.7, 1.15)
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
	Traque.choc = math.max(0, Traque.choc - dt * 5)

	-- Elle rôde : nappe sourde. Elle te course : percussions, plus fortes et plus rapides à chaque mètre perdu.
	Sons.boucle("Approche", if enChasse or not actif or peur < 0.25 then 0 else 0.25 + peur * 0.7, dt)
	local musique = Sons.boucle("Poursuite", if enChasse then 0.7 + peur * 0.6 else 0, dt * (if enChasse then 3 else 1))
	musique.PlaybackSpeed = 1 + peur * 0.14
end

return Traque
