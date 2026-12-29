-- Chef d'orchestre : connexions des joueurs et enchaînement des manches.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Dossier = script.Parent
local Carte = require(Dossier:WaitForChild("Carte"))
local Veilleur = require(Dossier:WaitForChild("Veilleur"))
local Donnees = require(Dossier:WaitForChild("Donnees"))
local Boutique = require(Dossier:WaitForChild("Boutique"))

local function evenement(nom)
	local e = Instance.new("RemoteEvent")
	e.Name = nom
	e.Parent = ReplicatedStorage
	return e
end
local Notifier = evenement("Notifier") -- serveur -> joueur : message
local Capture = evenement("Capture") -- serveur -> joueur : jumpscare
local Action = evenement("Action") -- joueur -> serveur : boutique et réanimation

local manche = nil -- état de la manche en cours

local function dire(joueur, texte)
	Notifier:FireClient(joueur, texte)
end
local function direATous(texte)
	Notifier:FireAllClients(texte)
end
Boutique.notifier = dire

local function racineVivante(joueur)
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	local r = perso and perso:FindFirstChild("HumanoidRootPart")
	return if h and h.Health > 0 then r else nil
end

local function deplacer(joueur, cf)
	local r = racineVivante(joueur)
	if r then
		r.Anchored = false
		r.AssemblyLinearVelocity = Vector3.zero
		joueur.Character:PivotTo(cf)
	end
	return r ~= nil
end

local function quitterCasier(joueur, replacer)
	if not manche then
		return
	end
	for _, casier in manche.carte.casiers do
		if casier.occupant == joueur then
			casier.occupant = nil
			joueur:SetAttribute("Cache", nil)
			if replacer then
				deplacer(joueur, casier.part.CFrame * CFrame.new(0, 0, -5))
			end
		end
	end
end

local function peutReanimer(joueur)
	return manche ~= nil
		and manche.statut[joueur] == "Attrape"
		and not manche.reanimes[joueur]
		and (manche.limite[joueur] or 0) > os.clock()
end

local function sortirDuJeu(joueur, statut)
	quitterCasier(joueur, false)
	manche.statut[joueur] = statut
	joueur:SetAttribute("Statut", statut)
end

local function attraper(joueur)
	if not manche or manche.statut[joueur] ~= "EnJeu" then
		return
	end
	sortirDuJeu(joueur, "Attrape")
	Capture:FireClient(joueur)
	local enVente = Config.Produits.Reanimation.Id > 0 or RunService:IsStudio()
	if not manche.reanimes[joueur] and (enVente or joueur:GetAttribute("Jetons") > 0) then
		manche.limite[joueur] = os.clock() + Config.FenetreReanimation
		joueur:SetAttribute("PeutReanimer", true)
	end
	deplacer(joueur, Carte.positionLobby())
	direATous(joueur.DisplayName .. " a été attrapé par le Veilleur")
end

local function reanimer(joueur)
	local d = Donnees.lire(joueur)
	if not d or d.Jetons < 1 or not peutReanimer(joueur) then
		return
	end
	if not deplacer(joueur, CFrame.new(Carte.centre(manche.carte.depart) + Vector3.new(0, 4, 0))) then
		return -- personnage en train de réapparaître : le jeton est conservé
	end
	Donnees.modifier(joueur, function(data)
		data.Jetons -= 1
	end)
	manche.reanimes[joueur] = true
	manche.statut[joueur] = "EnJeu"
	manche.protege[joueur] = os.clock() + Config.ProtectionReanimation
	joueur:SetAttribute("PeutReanimer", nil)
	joueur:SetAttribute("Statut", "EnJeu")
	direATous(joueur.DisplayName .. " est de retour !")
end
Boutique.reanimationRecue = reanimer

local dernierAppel = {}
Action.OnServerEvent:Connect(function(joueur, action, cle)
	-- Ne jamais faire confiance au client : types vérifiés, cadence limitée
	local t = os.clock()
	if type(action) ~= "string" or t - (dernierAppel[joueur] or 0) < 0.2 then
		return
	end
	dernierAppel[joueur] = t
	if action == "Reanimer" then
		if peutReanimer(joueur) then
			local d = Donnees.lire(joueur)
			if d and d.Jetons > 0 then
				reanimer(joueur)
			else
				if not manche.achat[joueur] then
					manche.achat[joueur] = true
					manche.limite[joueur] = t + Config.FenetreAchat
				end
				Boutique.acheterProduit(joueur, "Reanimation")
			end
		end
	elseif type(cle) == "string" then
		if action == "Amelioration" then
			Boutique.ameliorer(joueur, cle)
		elseif action == "Passe" then
			Boutique.acheterPasse(joueur, cle)
		elseif action == "Produit" and cle ~= "Reanimation" then
			Boutique.acheterProduit(joueur, cle)
		end
	end
end)

local function bonusQuotidien(joueur)
	local jour = os.time() // 86400
	local d = Donnees.lire(joueur)
	if not d or d.Jour >= jour then
		return
	end
	Donnees.modifier(joueur, function(data)
		data.Serie = if data.Jour == jour - 1 then math.min(data.Serie + 1, 7) else 1
		data.Jour = jour
	end)
	local gain = Donnees.recompenser(joueur, Config.PiecesQuotidien * d.Serie)
	dire(joueur, "Bonus du jour " .. d.Serie .. " : +" .. gain .. " pièces. Reviens demain !")
end

local function surPersonnage(joueur, perso)
	local h = perso:WaitForChild("Humanoid", 10)
	if h then
		h.Died:Connect(function()
			attraper(joueur)
		end)
	end
end

local function arrivee(joueur)
	joueur:SetAttribute("Statut", "Lobby")
	joueur.CharacterAdded:Connect(function(perso)
		surPersonnage(joueur, perso)
	end)
	if joueur.Character then
		task.spawn(surPersonnage, joueur, joueur.Character)
	end
	local present, sauvegardable = Donnees.charger(joueur)
	if not present then
		return
	end
	if not sauvegardable then
		dire(joueur, if RunService:IsStudio() then "Mode test : progression non sauvegardée" else "Sauvegarde indisponible, essaie de te reconnecter")
	end
	Boutique.verifierPasses(joueur)
	bonusQuotidien(joueur)
end

local function ramasser(joueur, fusible)
	if not manche or manche.statut[joueur] ~= "EnJeu" or fusible.pris or joueur:GetAttribute("Cache") then
		return
	end
	fusible.pris = true
	fusible.part:Destroy()
	manche.fusibles += 1
	workspace:SetAttribute("Fusibles", manche.fusibles)
	for autre, statut in manche.statut do
		if statut == "EnJeu" then
			Donnees.recompenser(autre, if autre == joueur then Config.PiecesFusible else Config.PiecesFusibleEquipe)
		end
	end
	if manche.fusibles >= manche.requis then
		Carte.ouvrirSortie(manche.carte)
		workspace:SetAttribute("SortieOuverte", true)
		direATous("LE COURANT EST REVENU ! Courez vers la SORTIE verte !")
	else
		direATous("Fusible trouvé ! Le Veilleur accélère...")
	end
end

local function utiliserCasier(joueur, casier)
	if not manche or manche.statut[joueur] ~= "EnJeu" then
		return
	end
	if casier.occupant == joueur then
		quitterCasier(joueur, true)
	elseif casier.occupant then
		dire(joueur, "Ce casier est occupé !")
	elseif joueur:GetAttribute("Cache") then
		return
	elseif manche.monstre.traque(joueur) then
		dire(joueur, "Il te voit ! Sème-le d'abord !")
	elseif deplacer(joueur, casier.part.CFrame * CFrame.new(0, -1, 0)) then
		casier.occupant = joueur
		joueur.Character.HumanoidRootPart.Anchored = true
		joueur:SetAttribute("Cache", true)
	end
end

local function jouerManche()
	local participants = {}
	for _, joueur in Players:GetPlayers() do
		if joueur:GetAttribute("Pret") and racineVivante(joueur) then
			table.insert(participants, joueur)
		end
	end
	if #participants == 0 then
		return
	end

	local requis = math.min(Config.FusiblesBase + #participants - 1, Config.FusiblesMax)
	local carte = Carte.construireManche(requis)
	manche = {
		carte = carte,
		requis = requis,
		fusibles = 0,
		statut = {}, -- [Player] = "EnJeu" | "Attrape" | "Evade"
		reanimes = {},
		limite = {},
		achat = {},
		protege = {},
	}
	workspace:SetAttribute("Fusibles", 0)
	workspace:SetAttribute("Requis", requis)
	workspace:SetAttribute("SortieOuverte", false)
	workspace:SetAttribute("Phase", "Manche")

	for i, joueur in participants do
		local angle = i / #participants * 2 * math.pi
		local pos = Carte.centre(carte.depart) + Vector3.new(math.cos(angle) * 7, 4, math.sin(angle) * 7)
		if deplacer(joueur, CFrame.new(pos)) then
			manche.statut[joueur] = "EnJeu"
			joueur:SetAttribute("Statut", "EnJeu")
			Donnees.recompenser(joueur, Config.PiecesParticipation)
		end
	end

	manche.monstre = Veilleur.lancer({
		manche = carte,
		attraper = attraper,
		fusibles = function()
			return manche.fusibles
		end,
		cibles = function()
			local liste = {}
			for joueur, statut in manche.statut do
				if statut == "EnJeu" and not joueur:GetAttribute("Cache") and (manche.protege[joueur] or 0) < os.clock() then
					table.insert(liste, joueur)
				end
			end
			return liste
		end,
	})
	for _, fusible in carte.fusibles do
		fusible.prompt.Triggered:Connect(function(joueur)
			ramasser(joueur, fusible)
		end)
	end
	for _, casier in carte.casiers do
		casier.prompt.Triggered:Connect(function(joueur)
			utiliserCasier(joueur, casier)
		end)
	end
	direATous("Trouvez " .. requis .. " fusibles. Le Veilleur se réveille dans " .. Config.Repit .. " s...")

	local fin = os.clock() + Config.DureeManche
	while true do
		local t = os.clock()
		workspace:SetAttribute("Temps", math.max(0, math.ceil(fin - t)))
		local enJeu, enAttente = 0, 0
		for joueur, statut in manche.statut do
			if statut == "EnJeu" then
				local r = racineVivante(joueur)
				if r and manche.fusibles >= requis and ((r.Position - carte.porte.Position) * Vector3.new(1, 0, 1)).Magnitude < 7 then
					sortirDuJeu(joueur, "Evade")
					Donnees.modifier(joueur, function(d)
						d.Evasions += 1
					end)
					local gain = Donnees.recompenser(joueur, Config.PiecesEvasion)
					deplacer(joueur, Carte.positionLobby())
					direATous(joueur.DisplayName .. " s'est évadé !")
					dire(joueur, "ÉVADÉ ! +" .. gain .. " pièces")
				else
					enJeu += 1
				end
			elseif peutReanimer(joueur) then
				enAttente += 1
			elseif joueur:GetAttribute("PeutReanimer") then
				joueur:SetAttribute("PeutReanimer", nil)
			end
		end
		if enJeu + enAttente == 0 or t >= fin then
			break
		end
		task.wait(0.2)
	end

	manche.monstre.arreter()
	local evades = 0
	for joueur, statut in manche.statut do
		if statut == "Evade" then
			evades += 1
		elseif statut == "EnJeu" then
			quitterCasier(joueur, false)
			deplacer(joueur, Carte.positionLobby())
		end
		joueur:SetAttribute("PeutReanimer", nil)
		joueur:SetAttribute("Statut", "Lobby")
	end
	manche = nil
	carte.dossier:Destroy()
	direATous(if evades > 0 then evades .. " survivant(s) cette nuit" else "Personne n'a survécu...")
end

Carte.construireLobby()
Boutique.demarrer()
workspace:SetAttribute("Phase", "Attente")

Players.PlayerAdded:Connect(arrivee)
for _, joueur in Players:GetPlayers() do
	task.spawn(arrivee, joueur)
end
Players.PlayerRemoving:Connect(function(joueur)
	quitterCasier(joueur, false)
	if manche then
		manche.statut[joueur] = nil
	end
	dernierAppel[joueur] = nil
	Donnees.liberer(joueur)
end)
game:BindToClose(Donnees.sauverTous)

task.spawn(function()
	while true do
		task.wait(120)
		Donnees.sauverTous()
	end
end)

while true do
	workspace:SetAttribute("Phase", "Attente")
	for restant = Config.Entracte, 1, -1 do
		workspace:SetAttribute("Temps", restant)
		task.wait(1)
	end
	jouerManche()
end
