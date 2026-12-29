-- La vue pendant la partie : dans les yeux du personnage, ou de dos, vivant comme fantôme.
-- Dans les deux cas, la souris tourne la caméra partout, vers le haut aussi, sans rien maintenir.
-- Un panneau s'ouvre, ou Alt gauche est maintenu : le curseur revient.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local View = { first = true, changed = nil }

-- Le réglage du joueur. S'il est illisible, on prend la valeur normale : sinon la caméra se figerait.
local settings
pcall(function()
	settings = UserSettings():GetService("UserGameSettings")
end)
local function sensitivity()
	local ok, value = pcall(function()
		return settings.MouseSensitivity
	end)
	return if ok and type(value) == "number" then value else 1
end

-- Passer des yeux du personnage à la vue de dos, et retour : touche N, molette, ou bouton
function View.set(on)
	if View.first ~= on then
		View.first = on
		if View.changed then
			View.changed(on)
		end
	end
end

-- playing() : vrai quand le joueur marche dans la maison ; guis : les interfaces à surveiller
function View.start(playing, cursor, guis)
	local player = Players.LocalPlayer
	local Beast = require(script.Parent:WaitForChild("Beast"))
	local screen = Instance.new("ScreenGui")
	screen.Name, screen.ResetOnSpawn = "FreeMouse", false
	-- Roblox libère la souris tant qu'un bouton « Modal » est visible
	local free = Instance.new("TextButton")
	free.Text, free.Modal, free.Visible = "", true, false
	free.Size, free.BackgroundTransparency = UDim2.fromOffset(1, 1), 1
	free.Parent = screen
	screen.Parent = player:WaitForChild("PlayerGui")

	local function windowOpen()
		for _, gui in guis do
			for _, panel in if gui.Enabled then gui:GetChildren() else {} do
				if panel:IsA("GuiObject") and panel.Visible and (panel:GetAttribute("Cursor") or panel:FindFirstChild("Close") and not panel:GetAttribute("Side")) then
					return true
				end
			end
		end
		return false
	end

	local inside, checkAt, window = false, 0, false
	local steering, last = false, nil -- de dos : la souris est tenue au centre, et la caméra la suit
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.N and playing() and not Beast.on() and not UserInputService:GetFocusedTextBox() then
			View.set(not View.first)
		end
	end)
	-- La molette, comme partout sur Roblox : en arrière on sort, à fond en avant on rentre
	UserInputService.InputChanged:Connect(function(input, taken)
		if taken or input.UserInputType ~= Enum.UserInputType.MouseWheel or Beast.on() or not playing() then
			return
		end
		local camera = workspace.CurrentCamera
		if input.Position.Z < 0 and inside then
			View.set(false)
		elseif input.Position.Z > 0 and not View.first and (camera.CFrame.Position - camera.Focus.Position).Magnitude < 2 then
			View.set(true)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if now >= checkAt then
			checkAt, window = now + 0.1, windowOpen()
		end
		-- Caché dans une armoire (corps ancré), on se voit de l'extérieur : dedans, il n'y a que du bois
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		-- La Bête se voit de dos : trop grande pour les yeux d'un humain
		local want = View.first and not Beast.on() and playing() and root ~= nil and not root.Anchored
		if want ~= inside then
			inside = want
			if want then
				player.CameraMode = Enum.CameraMode.LockFirstPerson
			else
				player.CameraMode = Enum.CameraMode.Classic
				player.CameraMinZoomDistance = if Beast.on() then 13 else 9 -- recule d'un cran, puis rend la molette
				task.delay(0.3, function()
					if not Beast.on() then
						player.CameraMinZoomDistance = 0.5
					end
				end)
			end
		end
		local pointer = window or cursor() or UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt)
		free.Visible = inside and pointer
		-- De dos, Roblox ne tourne la caméra que clic droit maintenu : elle restait bloquée. On la tourne nous-mêmes.
		local camera = workspace.CurrentCamera
		local steer = not inside and not pointer and UserInputService.MouseEnabled and root ~= nil and playing() and camera.CameraType == Enum.CameraType.Custom
		if steer then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			local move, now2 = UserInputService:GetMouseDelta(), camera.CFrame
			local still = last and last.LookVector:Dot(now2.LookVector) > 0.999999
			if steering and still and move.Magnitude > 0 then -- Roblox ne l'a pas déjà fait
				local focus = camera.Focus.Position
				local far = (now2.Position - focus).Magnitude
				local pitch, yaw = now2:ToOrientation()
				local gain = 0.0045 * sensitivity()
				pitch = math.clamp(pitch - move.Y * gain, -1.3, 1.3)
				local turn = CFrame.fromOrientation(pitch, yaw - move.X * gain, 0)
				camera.CFrame = CFrame.new(focus) * turn * CFrame.new(0, 0, far)
			end
			last = camera.CFrame
		elseif steering then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			last = nil
		end
		steering = steer
	end)
end

return View
