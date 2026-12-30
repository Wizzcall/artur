-- Français par défaut ; anglais pour les autres langues.
local EN = {
	["TIR"] = "SHOOT", ["PASSE"] = "PASS", ["CENTRE"] = "LOB", ["DRIBBLE"] = "SKILL", ["TACLE"] = "TACKLE", ["APPEL"] = "CALL", ["GLISSADE"] = "SLIDE", ["REPRISE"] = "VOLLEY", ["PLONGEON"] = "DIVE", ["SPRINT"] = "SPRINT", ["DÉGAGE"] = "CLEAR",
	["JOUER"] = "PLAY", ["PROGRESSER"] = "UPGRADE", ["BOUTIQUE"] = "SHOP", ["AIDE"] = "HELP", ["JOUER MAINTENANT"] = "PLAY NOW", ["REPRENDRE"] = "RESUME", ["QUITTER LE TERRAIN"] = "LEAVE THE PITCH", ["Choisis ton poste"] = "Pick your position", ["LIBRE"] = "FREE",
	["BUT !"] = "GOAL!", ["RALENTI"] = "REPLAY", ["PASSE DÉCISIVE"] = "ASSIST", ["CONTRE SON CAMP"] = "OWN GOAL", ["MI-TEMPS"] = "HALF TIME", ["BUT EN OR"] = "GOLDEN GOAL", ["Le prochain but gagne"] = "Next goal wins", ["FAUTE"] = "FOUL", ["PENALTY"] = "PENALTY", ["COUP FRANC"] = "FREE KICK", ["CORNER"] = "CORNER", ["TOUCHE"] = "THROW-IN", ["SIX MÈTRES"] = "GOAL KICK", ["COUP D'ENVOI"] = "KICK-OFF", ["ARRÊT !"] = "SAVE!", ["À TOI DE JOUER"] = "YOUR BALL", ["VICTOIRE"] = "VICTORY", ["DÉFAITE"] = "DEFEAT", ["MATCH NUL"] = "DRAW", ["HOMME DU MATCH"] = "PLAYER OF THE MATCH", ["Prochain match dans un instant"] = "Next match in a moment",
	["Gardien"] = "Goalkeeper", ["Défenseur gauche"] = "Left back", ["Défenseur droit"] = "Right back", ["Milieu"] = "Midfielder", ["Ailier gauche"] = "Left winger", ["Ailier droit"] = "Right winger", ["Buteur"] = "Striker",
	["VITESSE"] = "PACE", ["DÉFENSE"] = "DEFENSE", ["ENDURANCE"] = "STAMINA", ["Tu cours plus vite"] = "You run faster", ["Tirs plus forts et plus précis"] = "Stronger, sharper shots", ["Passes plus précises"] = "Sharper passes", ["On te prend moins la balle"] = "Harder to dispossess", ["Tacles et arrêts plus sûrs"] = "Better tackles and saves", ["Tu sprintes plus longtemps"] = "You sprint longer",
	["TIRS"] = "SHOTS", ["CÉLÉBRATIONS"] = "CELEBRATIONS", ["CRAMPONS"] = "BOOTS", ["ÉQUIPÉ"] = "EQUIPPED", ["ÉQUIPER"] = "EQUIP", ["Pas assez de pièces"] = "Not enough coins", ["C'est à toi !"] = "It's yours!", ["MAX"] = "MAX", ["Buts"] = "Goals", ["Passes"] = "Assists", ["Victoires"] = "Wins",
	["Classique"] = "Classic", ["Boulet de feu"] = "Fireball", ["Tir glacé"] = "Ice shot", ["Foudre"] = "Lightning", ["Pied d'or"] = "Golden foot", ["Les bras au ciel"] = "Arms up", ["Glissade à genoux"] = "Knee slide", ["L'avion"] = "The plane", ["Salto arrière"] = "Backflip", ["Le roi"] = "The king", ["Noir cuir"] = "Black leather", ["Rouge vif"] = "Bright red", ["Vert électrique"] = "Electric green", ["Dorés"] = "Golden",
	["CAMÉRA : JOUEUR"] = "CAMERA: PLAYER", ["CAMÉRA : TÉLÉ"] = "CAMERA: TV", ["CAMÉRA : LIBRE"] = "CAMERA: FREE",
	["Garde le doigt sur TIR pour charger, glisse-le pour viser, lâche pour frapper."] = "Hold SHOOT to charge, slide your finger to aim, release to strike.", ["Pousse le joystick vers un coéquipier, puis PASSE. CENTRE l'envoie en l'air."] = "Push the stick towards a teammate, then PASS. LOB sends it in the air.", ["DRIBBLE te décale d'un coup : on ne peut plus te tacler un instant."] = "SKILL jukes you sideways: you can't be tackled for a moment.", ["TACLE de face, GLISSADE de loin. Par derrière, c'est faute !"] = "TACKLE from the front, SLIDE from afar. From behind, it's a foul!", ["APPEL : tes coéquipiers te passent la balle."] = "CALL: teammates pass you the ball.", ["Marque, passe, défends : tout rapporte des pièces pour progresser."] = "Score, assist, defend: everything earns coins to upgrade.",
}
local francais = true
pcall(function()
	francais = string.sub(string.lower(game:GetService("Players").LocalPlayer.LocaleId), 1, 2) == "fr"
end)
return function(t)
	return if francais then t else EN[t] or t
end
