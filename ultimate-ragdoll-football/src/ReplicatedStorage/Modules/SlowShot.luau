--[[
	SlowShot (ModuleScript, côté client) — ReplicatedStorage/Modules/SlowShot
	Le dernier tir au ralenti. Le tir se joue à vitesse réelle sur le serveur, seul juge du but ; à l'écran, on le voit
	au ralenti : chaque image du ballon, du tireur et du gardien est enregistrée puis rejouée à SlowRate par des copies,
	pendant que les originaux sont cachés. Le serveur attend un peu avant d'annoncer le résultat : le suspense reste entier.
	Le ballon visible est celui de BallFX : pendant le ralenti, il le place à SlowShot.ballPosition().
	Un vrai joueur qui garde le but ne voit pas le ralenti : il doit réagir au tir en direct.
]]

local SceneActor = require(script.Parent.SceneActor)
local SceneDefinitions = require(script.Parent.SceneDefinitions)

local SlowShot = {}

local run = nil -- { frames, start, index, ball, shown, ghosts, live, hidden, dir, goal }

-- Où montrer le ballon, ou nil hors ralenti
function SlowShot.ballPosition()
	return run and run.shown
end

-- Masque les vraies pièces chez ce joueur seulement ; renvoie de quoi les remettre
local function hidden(live)
	local list = { parts = {}, guis = {} }
	for _, model in live do
		local items = model:GetDescendants()
		table.insert(items, model)
		for _, item in items do
			if item:IsA("BasePart") or item:IsA("Decal") then
				table.insert(list.parts, item)
			elseif (item:IsA("SurfaceGui") or item:IsA("BillboardGui") or item:IsA("Trail")) and item.Enabled then
				table.insert(list.guis, item)
				item.Enabled = false
			end
		end
	end
	return list
end

-- characters : tireur puis gardien (le gardien peut manquer). goal : centre du but visé, dir : -1 ou 1
function SlowShot.start(ball, characters, goal, dir)
	SlowShot.stop()
	local folder = Instance.new("Folder")
	folder.Name = "URF_SlowShot"
	folder.Parent = workspace
	local ghosts, live = {}, {}
	for _, character in characters do
		local puppet = SceneActor.puppet(character, folder)
		if puppet then
			table.insert(ghosts, puppet)
			table.insert(live, character)
		end
	end
	run = {
		folder = folder,
		frames = {},
		start = os.clock(),
		index = 1,
		ball = ball,
		shown = ball.Position,
		ghosts = ghosts,
		live = live,
		dir = dir,
		goal = goal,
	}
	run.hidden = hidden(live)
	SlowShot.step()
end

-- À appeler à chaque image : enregistre le direct, montre le ralenti. Renvoie position, point regardé, champ de vision
function SlowShot.step()
	if not run then
		return nil
	end
	local now = os.clock() - run.start
	local record = { time = now, ball = run.ball.Position }
	for index, character in run.live do
		record[index] = SceneActor.limbs(character)
	end
	table.insert(run.frames, record)
	for _, part in run.hidden.parts do
		part.LocalTransparencyModifier = 1
	end

	local head = now * SceneDefinitions.SlowRate
	while run.frames[run.index + 1] and run.frames[run.index + 1].time <= head do
		run.index += 1
	end
	local from = run.frames[run.index]
	local to = run.frames[run.index + 1] or from
	local span = to.time - from.time
	local t = span > 0 and math.clamp((head - from.time) / span, 0, 1) or 0
	run.shown = from.ball:Lerp(to.ball, t)
	for index, ghost in run.ghosts do
		SceneActor.place(ghost, from[index], to[index], t)
	end

	-- La caméra suit le ballon par-derrière et finit sur le but
	local ball = run.shown
	local progress = math.clamp(1 - math.abs(run.goal.X - ball.X) / 24, 0, 1)
	local offset = Vector3.new(-run.dir * (13 - 1.5 * progress), 3.4 - 0.6 * progress, 3)
	local target = ball:Lerp(Vector3.new(run.goal.X, run.goal.Y + 3.4, run.goal.Z * 0.75 + ball.Z * 0.25), 0.7)
	return ball + offset, target, 50 + 4 * progress
end

function SlowShot.stop()
	if not run then
		return
	end
	for _, part in run.hidden.parts do
		part.LocalTransparencyModifier = 0
	end
	for _, gui in run.hidden.guis do
		gui.Enabled = true
	end
	run.folder:Destroy()
	run = nil
end

return SlowShot
