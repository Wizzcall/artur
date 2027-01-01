-- Le son du stade : la foule, les chants, les réactions, et les pas dans l'herbe.
local Images = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Images"))
local Style = require(script.Parent:WaitForChild("Style"))
local Ambiance = {}
local dossier = Style.creer("Folder", { Name = "SonsTribunes" }, workspace)
local function son(nom, boucle)
	return Style.creer("Sound", { Name = nom, SoundId = "rbxassetid://" .. Images.Sons[nom], Looped = boucle, Volume = 0 }, dossier)
end
-- Trois couches : la rumeur, toujours là ; la tribune, qui monte avec le jeu ; les chants, par moments
local rumeur, foule, tribune = son("Ambiance", true), son("Foule", true), son("Tribune", true)
local chants = { son("Chant0", true), son("Chant1", true), son("Chant2", true) }
for _, s in { rumeur, foule, tribune } do
	s:Play()
end
local chant, finChant, prochain, dernier = nil, 0, 0, 0
local chaud = 0
local function monter(s, v, k)
	s.Volume += (v - s.Volume) * k
end
-- Un chant descend des tribunes ; `n` : lequel, sinon un autre que le dernier
function Ambiance.chanter(duree, n)
	n = n or (dernier + math.random(1, 2) - 1) % 3 + 1
	dernier = n
	if chant ~= chants[n] then
		chant = chants[n]
		chant.TimePosition = 0
		chant:Play()
	end
	finChant = os.clock() + duree
	prochain = finChant + math.random(14, 26)
end
-- phase : du match ; ferveur : 0 à 2 ; danger : 0 à 1, le ballon près d'un but
function Ambiance.image(t, dt, menu, phase, ferveur, danger)
	local stade = Style.volumes.Stade
	local fond = if menu then 0.3 else 1
	chaud += (math.clamp(ferveur * 0.55 + danger * 0.45, 0, 1.2) - chaud) * math.min(1, dt * (if ferveur > 1 then 6 else 1.5))
	local k = math.min(1, dt * 3)
	monter(rumeur, (0.1 + chaud * 0.16) * fond * stade, k)
	monter(foule, (0.62 + chaud * 0.5) * fond * stade, k)
	monter(tribune, (if menu then 0 else 0.1 + chaud * 0.85) * stade, k)
	if not menu and t > prochain then
		if phase == "Jeu" or phase == "Presentation" then
			Ambiance.chanter(math.random(15, 24))
		end
	end
	for _, s in chants do
		local voulu = if s == chant and t < finChant and not menu then (0.17 + math.min(chaud, 1) * 0.07) * stade else 0
		monter(s, voulu, math.min(1, dt * 1.1)) -- il naît et s'éteint doucement, comme un virage qui s'y met
		if voulu == 0 and s.Volume < 0.004 and s.Playing then
			s:Stop()
			if s == chant then
				chant = nil
			end
		end
	end
end
------------------------------------------------ les pas dans l'herbe
local pas, tour, dernierPas = {}, 0, 0
for i = 1, 10 do
	pas[i] = son("Herbe" .. (i - 1) % 5, false)
end
local PORTEE = 26
-- `mien` : mon joueur, à peine plus présent ; les autres seulement tout près de lui
function Ambiance.pas(allure, loin, mien)
	local t = os.clock()
	if loin > PORTEE or not mien and t - dernierPas < 0.07 then
		return
	end
	dernierPas = t
	tour = tour % #pas + 1
	local s = pas[tour]
	local force = 0.05 + 0.07 * math.clamp((allure - 4) / 20, 0, 1)
	s.Volume = force * (if mien then 1 else 0.45 * (1 - loin / PORTEE)) * Style.volumes.Effets
	s.PlaybackSpeed = 0.88 + math.random() * 0.24
	s:Play()
end
return Ambiance
