--[[
	SceneDefinitions (ModuleScript) — ReplicatedStorage/Modules/SceneDefinitions
	Les scènes à caméra verrouillée, comme dans la bande-annonce : durée, plans, textes. Aucun effet sur les règles.
	  Intro    : tunnel, stade, duel feu et foudre des deux capitaines, avant le coup d'envoi
	  Penalty  : le tireur puis le gardien, pendant la mise en place
	  LastShot : le tir qui peut décider du match (tireur, gardien, regard, ballon), suivi du ralenti (SlowShot)
	  Goal     : le buteur, juste après son but
	  Winner   : les vainqueurs, à la fin du match
	Le serveur (SceneManager) décide quand une scène commence et finit ; Scenes (client) la montre.

	Un plan = { length, view(ctx, t), text?, sub?, stage?, flash? } ; t va de 0 à 1.
	view renvoie : position de la caméra, point regardé, champ de vision.
]]

local SceneDefinitions = {}

SceneDefinitions.DuelGap = 5 -- distance de chaque capitaine au centre
SceneDefinitions.SlowRate = 0.17 -- vitesse du ralenti du dernier tir
SceneDefinitions.SlowHold = 3 -- s : attente maximale du serveur pendant le ralenti
SceneDefinitions.DecisiveSeconds = 30 -- un penalty sifflé dans les dernières secondes est aussi un « dernier tir »

local UP = Vector3.new(0, 1, 0)

local function mix(a, b, t)
	return a + (b - a) * t
end
local function out(t) -- départ rapide, arrivée douce
	return 1 - (1 - t) ^ 3
end

---------------------------------------------------------------- Plans

-- Tunnel : repère du tunnel, les joueurs avancent vers -Z. ctx.file(t) = position de la tête de file
local function tunnel(ctx, x, y, z)
	return ctx.tunnel * Vector3.new(x, y, z)
end

local TUNNEL = {
	{
		length = 1.9,
		stage = "Tunnel",
		view = function(ctx, t)
			local z = ctx.file(t * 1.9)
			return tunnel(ctx, mix(-0.9, 0.6, t), mix(1.3, 2.4, t), z - mix(12, 9, t)), tunnel(ctx, 0, 3.6, z + 4), 46
		end,
	},
	{
		length = 1.2,
		stage = "Tunnel",
		view = function(ctx, t)
			local z = ctx.file(1.9 + t * 1.2)
			return tunnel(ctx, -5.6, 0.8, z - mix(4.4, 3.2, t)), tunnel(ctx, -2, 1.3, z + 3.6), 46
		end,
	},
	{
		length = 1.4,
		stage = "Tunnel",
		flash = true, -- éblouissement en sortant
		view = function(ctx, t)
			local z = ctx.file(3.1 + t * 1.4)
			return tunnel(ctx, 0, mix(4.2, 4.8, t), z + mix(23, 13, t * t)),
				tunnel(ctx, 0, 4.2, z - 14),
				mix(46, 58, t * t)
		end,
	},
}

local STADIUM = {
	length = 1.6,
	stage = "Stadium",
	text = "title",
	view = function(ctx, t)
		local angle = mix(-2.4, -1.75, out(t))
		local position = ctx.center + Vector3.new(math.cos(angle) * 62, mix(34, 22, t), math.sin(angle) * 44)
		return position, ctx.center + Vector3.new(0, mix(16, 6, t), 0), 62
	end,
}

-- Un capitaine en contre-plongée ; from = "home" ou "away"
local function captain(from, facing, stage)
	return {
		length = 1.25,
		stage = stage,
		text = from,
		sub = from .. "Team",
		flash = "start",
		view = function(ctx, t)
			local spot = ctx[from]
			local toCenter = (ctx.center - spot) * Vector3.new(1, 0, 1)
			local front = toCenter.Unit
			local side = Vector3.new(-front.Z, 0, front.X) * facing
			-- De biais : le ballon, au centre, reste hors du cadre
			return spot + front * mix(4.7, 3.9, t) + side * 5.4 - UP * 1.7, spot + UP * 0.9, 50
		end,
	}
end

local FACE_OFF = {
	length = 1.9,
	stage = "FaceOff",
	text = "versus",
	view = function(ctx, t)
		local axis = (ctx.away - ctx.home).Unit
		local side = Vector3.new(-axis.Z, 0, axis.X)
		return ctx.center + side * mix(18, 13.5, out(t)) + UP * mix(2.6, 1.7, t), ctx.center + UP * 2.7, 46
	end,
}

-- Penaltys : dir = sens du but visé (-1 ou 1 sur X)
local function behindShooter(length, text)
	return {
		length = length,
		text = text,
		view = function(ctx, t)
			local e = out(t)
			local position = ctx.shooter + Vector3.new(-ctx.dir * mix(13, 9.5, e), mix(4.6, 1.4, e), mix(6.5, 4.4, e))
			return position, ctx.ball + Vector3.new(ctx.dir * 14, 2.2, -1.6), 46
		end,
	}
end
local function keeperFace(length)
	return {
		length = length,
		view = function(ctx, t)
			local position = ctx.keeper + Vector3.new(-ctx.dir * mix(8, 6.6, t), 0.4, 1.5)
			return position, ctx.keeper + UP * 1, 40
		end,
	}
end

local SHOTS = {
	Intro = {
		TUNNEL[1],
		TUNNEL[2],
		TUNNEL[3],
		STADIUM,
		captain("home", 1, "Home"),
		captain("away", -1, "Away"),
		FACE_OFF,
	},
	Penalty = { behindShooter(1.4, "title"), keeperFace(1) },
	LastShot = {
		behindShooter(1.6, "title"),
		keeperFace(1.1),
		{ -- le regard du tireur
			length = 1.2,
			view = function(ctx, t)
				local position = ctx.shooter + Vector3.new(ctx.dir * mix(5.4, 4.6, t), 1.9, 1.1)
				return position, ctx.shooter + UP * 1.9, 38
			end,
		},
		{ -- le ballon et le pied
			length = 0.9,
			view = function(ctx, t)
				local position = ctx.ball + Vector3.new(ctx.dir * mix(7.6, 6.2, t), 0.2, mix(5, 4, t))
				return position, ctx.ball - Vector3.new(ctx.dir * 2.6, -0.5, 0), 40
			end,
		},
	},
	Goal = {
		{
			length = 2.6,
			view = function(ctx, t)
				local angle = mix(-0.5, 0.35, t)
				local front = CFrame.Angles(0, angle, 0) * ctx.front
				return ctx.target + front * mix(11, 8, out(t)) + UP * mix(0.4, 1.6, t), ctx.target + UP * 1, 50
			end,
		},
	},
	Winner = {
		{
			length = 4.6,
			view = function(ctx, t)
				local angle = mix(-0.55, 0.4, t)
				local front = CFrame.Angles(0, angle, 0) * ctx.front
				return ctx.target + front * mix(20, 14, out(t)) + UP * mix(-1.2, 1.4, t), ctx.target + UP * 1.6, 50
			end,
		},
	},
}

SceneDefinitions.Shots = SHOTS

---------------------------------------------------------------- Lecture

function SceneDefinitions.duration(name)
	local total = 0
	for _, shot in SHOTS[name] do
		total += shot.length
	end
	return total
end

-- Plan à l'instant donné : plan, avancement (0 à 1), numéro. Après la fin : le dernier plan, tenu
function SceneDefinitions.at(name, elapsed)
	local shots = SHOTS[name]
	local start = 0
	for index, shot in shots do
		if elapsed < start + shot.length or index == #shots then
			return shot, math.clamp((elapsed - start) / shot.length, 0, 1), index
		end
		start += shot.length
	end
	return nil
end

--[[
	Ce tir peut-il être le dernier de la séance ? score, taken = { Home, Away } avant le tir ; team tire ;
	last = l'équipe qui tire en second dans chaque manche ; rounds = nombre de tirs prévus par équipe.
]]
function SceneDefinitions.isDecisive(score, taken, team, last, rounds, suddenDeath)
	local other = team == "Home" and "Away" or "Home"
	if suddenDeath then
		return team == last -- le premier tir d'une manche ne termine jamais la mort subite
	end
	for _, goal in { 0, 1 } do
		local mine = score[team] + goal
		local myRest = rounds - taken[team] - 1
		local theirRest = rounds - taken[other]
		if mine > score[other] + theirRest or mine + myRest < score[other] then
			return true
		end
	end
	return false
end

return SceneDefinitions
