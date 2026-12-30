-- La fin de manche, filmée : les gagnants devant le décor, la caméra glisse vers eux.
local Final = { actif = false }
local camera = workspace.CurrentCamera
local debut, duree = 0, 8
-- Trajet : large et bas, puis on se rapproche du vainqueur
local DE, VERS = Vector3.new(-13, 3, -21), Vector3.new(3.4, 4.2, -14)
local VISE_DE, VISE_VERS = Vector3.new(4, 6.5, 6), Vector3.new(3.2, 4.4, 1)

function Final.commencer(secondes)
	Final.actif, debut, duree = true, os.clock(), secondes
	camera.CameraType = Enum.CameraType.Scriptable
end
function Final.image()
	local u = math.clamp((os.clock() - debut) / duree, 0, 1)
	u = 1 - (1 - u) ^ 3
	camera.CFrame = CFrame.lookAt(DE:Lerp(VERS, u), VISE_DE:Lerp(VISE_VERS, u))
	camera.FieldOfView = 58 - 14 * u
end
function Final.arreter(humanoide)
	if Final.actif then
		Final.actif = false
		camera.CameraType = Enum.CameraType.Custom
		if humanoide then
			camera.CameraSubject = humanoide
		end
	end
end
return Final
