-- SoundMap (ModuleScript) — ReplicatedStorage/Modules/SoundMap
-- Écrit par tools/sons/fabriquer.py : où se trouve chaque son dans les 10 fichiers audio (secondes). Ne pas modifier.

return {
	Effects = {
		Kick = { file = "Effets", from = 0.250, to = 0.950, volume = 0.8 },
		KickHard = { file = "Effets", from = 1.200, to = 2.800, volume = 0.9 },
		Pass = { file = "Effets", from = 3.050, to = 3.550, volume = 0.55 },
		Bounce = { file = "Effets", from = 3.800, to = 4.300, volume = 0.8 },
		Tackle = { file = "Effets", from = 4.550, to = 5.750, volume = 0.7 },
		Net = { file = "Effets", from = 6.000, to = 7.400, volume = 0.8 },
		Save = { file = "Effets", from = 7.650, to = 8.650, volume = 0.8 },
		Goal = { file = "Effets", from = 8.900, to = 14.900, volume = 0.7 },
		Special = { file = "Effets", from = 15.150, to = 17.750, volume = 0.8 },
		Energy = { file = "Effets", from = 18.000, to = 19.600, volume = 0.8 },
		WhistleShort = { file = "Effets", from = 19.850, to = 21.170, volume = 0.7 },
		WhistleFoul = { file = "Effets", from = 21.420, to = 23.150, volume = 0.7 },
		WhistleGoal = { file = "Effets", from = 23.400, to = 25.450, volume = 0.7 },
		WhistleEnd = { file = "Effets", from = 25.700, to = 29.120, volume = 0.7 },
		CrowdCheer = { file = "Effets", from = 29.370, to = 38.370, volume = 0.9 },
		CrowdOoh = { file = "Effets", from = 38.620, to = 41.620, volume = 0.7 },
		CrowdBoo = { file = "Effets", from = 41.870, to = 46.070, volume = 0.6 },
		CrowdChant = { file = "Effets", from = 46.320, to = 55.891, volume = 0.5 },
		Thunder = { file = "Effets", from = 56.141, to = 62.141, volume = 0.9 },
		Firework = { file = "Effets", from = 62.391, to = 65.391, volume = 0.5 },
		Confetti = { file = "Effets", from = 65.641, to = 67.641, volume = 0.6 },
		Tension = { file = "Effets", from = 67.891, to = 71.891, volume = 0.5 },
		Click = { file = "Effets", from = 72.141, to = 72.391, volume = 0.35 },
		Open = { file = "Effets", from = 72.641, to = 73.241, volume = 0.35 },
		Coins = { file = "Effets", from = 73.491, to = 74.691, volume = 0.6 },
		LevelUp = { file = "Effets", from = 74.941, to = 77.541, volume = 0.7 },
		CrowdAmbience = { file = "Ambiances", from = 0.250, to = 24.250, volume = 0.5, looped = true },
		Rain = { file = "Ambiances", from = 24.500, to = 44.500, volume = 0.5, looped = true },
		Heartbeat = { file = "Ambiances", from = 44.750, to = 52.750, volume = 0.9, looped = true },
	},
	Music = {
		Nova = {
			{ title = "Lumières", file = "MusiqueNova", from = 0.250, to = 62.850 },
			{ title = "Carnaval", file = "MusiqueNova", from = 63.100, to = 126.652 },
			{ title = "L'entrée des joueurs", file = "MusiqueNova", from = 126.902, to = 190.455 },
		},
		Cauldron = {
			{ title = "La fanfare du quartier", file = "MusiqueCauldron", from = 0.250, to = 71.421 },
			{ title = "La montée", file = "MusiqueCauldron", from = 71.671, to = 135.224 },
			{ title = "Coin de rue", file = "MusiqueCauldron", from = 135.474, to = 204.281 },
		},
		Volcano = {
			{ title = "La tribu", file = "MusiqueVolcano", from = 0.250, to = 64.785 },
			{ title = "Lave", file = "MusiqueVolcano", from = 65.035, to = 122.493 },
			{ title = "Tambours de guerre", file = "MusiqueVolcano", from = 122.743, to = 184.420 },
		},
		Coliseum = {
			{ title = "Les trompes", file = "MusiqueColiseum", from = 0.250, to = 67.935 },
			{ title = "La tribune", file = "MusiqueColiseum", from = 68.185, to = 133.736 },
			{ title = "La légion", file = "MusiqueColiseum", from = 133.986, to = 207.697 },
		},
		Crown = {
			{ title = "Palais d'or", file = "MusiqueCrown", from = 0.250, to = 62.850 },
			{ title = "Soir de gala", file = "MusiqueCrown", from = 63.100, to = 128.651 },
			{ title = "Le trophée", file = "MusiqueCrown", from = 128.901, to = 193.436 },
		},
		Academy = {
			{ title = "Matin calme", file = "MusiqueAcademy", from = 0.250, to = 76.696 },
			{ title = "Été", file = "MusiqueAcademy", from = 76.946, to = 142.497 },
			{ title = "Bord de mer", file = "MusiqueAcademy", from = 142.747, to = 213.918 },
		},
		Skyline = {
			{ title = "Néons", file = "MusiqueSkyline", from = 0.250, to = 67.935 },
			{ title = "Funk des toits", file = "MusiqueSkyline", from = 68.185, to = 141.896 },
			{ title = "Nuit blanche", file = "MusiqueSkyline", from = 142.146, to = 206.681 },
		},
		Menu = {
			{ title = "Le vestiaire", file = "MusiqueMenu", from = 0.250, to = 82.850 },
			{ title = "Le coup d'envoi", file = "MusiqueMenu", from = 83.100, to = 134.529 },
		},
	},
}
