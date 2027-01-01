-- Les gestes des footballeurs : articulations animées par-dessus la course.
-- Chaque geste : { durée, { instant, { articulation = { x, y, z } en degrés, haut = montée en studs } }, ... }
local Allure = require(script.Parent:WaitForChild("Allure"))
local Gestes = {}
local ARTICULATIONS = { Root = "LowerTorso", Waist = "UpperTorso", Neck = "Head", RightHip = "RightUpperLeg", LeftHip = "LeftUpperLeg", RightKnee = "RightLowerLeg", LeftKnee = "LeftLowerLeg", RightAnkle = "RightFoot", LeftAnkle = "LeftFoot", RightShoulder = "RightUpperArm", LeftShoulder = "LeftUpperArm", RightElbow = "RightLowerArm", LeftElbow = "LeftLowerArm" }
Gestes.Liste = {
	Tir = { 0.62, { 0.09, { RightHip = { -55, 0, 0 }, RightKnee = { -75, 0, 0 }, Waist = { 8, -22, 0 }, LeftShoulder = { 40, 0, -60 }, RightShoulder = { -40, 0, 20 }, Root = { 8, 0, 0 } } }, { 0.2, { RightHip = { 85, 0, 0 }, RightKnee = { -8, 0, 0 }, Waist = { -16, 26, 0 }, LeftShoulder = { -40, 0, -50 }, RightShoulder = { 50, 0, 30 }, Root = { 12, 0, 0 }, haut = 0.25 } }, { 0.36, { RightHip = { 60, 0, 0 }, RightKnee = { -25, 0, 0 }, Waist = { -8, 14, 0 }, LeftShoulder = { -20, 0, -30 } } } },
	Passe = { 0.42, { 0.07, { RightHip = { -30, 25, 0 }, RightKnee = { -40, 0, 0 }, Waist = { 0, -10, 0 } } }, { 0.16, { RightHip = { 45, 35, 0 }, RightKnee = { -8, 0, 0 }, Waist = { -6, 10, 0 }, LeftShoulder = { 10, 0, -30 } } } },
	Tacle = { 0.42, { 0.13, { RightHip = { 58, 0, 0 }, RightKnee = { -5, 0, 0 }, LeftKnee = { -35, 0, 0 }, LeftHip = { 20, 0, 0 }, Waist = { -22, 0, 0 }, haut = -0.35 } } },
	Glissade = { 1.25, { 0.12, { Root = { 62, 0, 0 }, RightHip = { 28, 0, 0 }, LeftHip = { 70, 0, 0 }, LeftKnee = { -95, 0, 0 }, Waist = { -28, 0, 0 }, RightShoulder = { -70, 0, 40 }, LeftShoulder = { 50, 0, -40 }, haut = -1.65 } }, { 0.75, { Root = { 66, 0, 0 }, RightHip = { 24, 0, 0 }, LeftHip = { 70, 0, 0 }, LeftKnee = { -95, 0, 0 }, Waist = { -30, 0, 0 }, RightShoulder = { -70, 0, 40 }, haut = -1.65 } } },
	Chute = { 1.05, { 0.18, { Root = { -72, 0, 0 }, RightShoulder = { 130, 0, 0 }, LeftShoulder = { 120, 0, 0 }, RightKnee = { -50, 0, 0 }, haut = -1.6 } }, { 0.7, { Root = { -80, 0, 0 }, RightShoulder = { 110, 0, 0 }, LeftShoulder = { 110, 0, 0 }, LeftKnee = { -50, 0, 0 }, haut = -1.65 } } },
	Tete = { 0.55, { 0.12, { Waist = { 22, 0, 0 }, Neck = { 18, 0, 0 }, RightKnee = { -50, 0, 0 }, LeftKnee = { -40, 0, 0 }, RightShoulder = { 40, 0, 40 }, LeftShoulder = { 40, 0, -40 }, haut = 2.6 } }, { 0.24, { Waist = { -30, 0, 0 }, Neck = { -22, 0, 0 }, RightKnee = { -20, 0, 0 }, haut = 2.4 } } },
	Touche = { 0.45, { 0.08, { Waist = { 20, 0, 0 }, RightShoulder = { 190, 0, 0 }, LeftShoulder = { 190, 0, 0 } } }, { 0.2, { Waist = { -20, 0, 0 }, RightShoulder = { 110, 0, 0 }, LeftShoulder = { 110, 0, 0 } } } },
	Prise = { 0.6, { 0.1, { RightShoulder = { 95, 0, -14 }, LeftShoulder = { 95, 0, 14 }, Waist = { -10, 0, 0 } } }, { 0.4, { RightShoulder = { 70, 0, -20 }, LeftShoulder = { 70, 0, 20 }, RightElbow = { 40, 0, 0 }, LeftElbow = { 40, 0, 0 } } } },
	Appel = { 0.9, { 0.12, { RightShoulder = { 172, 0, 10 } } }, { 0.7, { RightShoulder = { 160, 0, -12 } } } },
	Deception = { 3, { 0.4, { RightShoulder = { 150, 0, -35 }, LeftShoulder = { 150, 0, 35 }, RightElbow = { 95, 0, 0 }, LeftElbow = { 95, 0, 0 }, Neck = { -28, 0, 0 } } }, { 2.6, { RightShoulder = { 150, 0, -35 }, LeftShoulder = { 150, 0, 35 }, RightElbow = { 95, 0, 0 }, LeftElbow = { 95, 0, 0 }, Neck = { -32, 0, 0 } } } },
	-- Dribbles, dessinés pour un départ vers la droite
	Roulette = { 0.48, { 0.12, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -8, -90, -8 }, RightKnee = { -40, 0, 0 }, LeftKnee = { -25, 0, 0 }, haut = -0.3 } }, { 0.24, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -10, -180, 0 }, RightHip = { 25, 0, 0 }, RightKnee = { -50, 0, 0 }, LeftKnee = { -30, 0, 0 }, haut = -0.38 } }, { 0.36, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -8, -270, 8 }, LeftHip = { 30, 0, 0 }, LeftKnee = { -45, 0, 0 }, haut = -0.3 } }, { 0.47, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { 0, -360, 0 } } } },
	Crochet = { 0.42, { 0.1, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -6, 0, 16 }, Waist = { -8, 22, 0 }, RightHip = { 38, 0, 20 }, RightKnee = { -30, 0, 0 }, LeftKnee = { -35, 0, 0 }, haut = -0.35 } }, { 0.24, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -8, -28, -22 }, Waist = { -6, -18, 0 }, RightHip = { 10, 0, -14 }, RightKnee = { -45, 0, 0 }, LeftHip = { 20, 0, -18 }, LeftKnee = { -40, 0, 0 }, haut = -0.4 } } },
	Passement = { 0.62, { 0.1, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -6, 0, 8 }, RightHip = { 48, 0, -22 }, RightKnee = { -35, 0, 0 }, LeftKnee = { -28, 0, 0 }, haut = -0.25 } }, { 0.2, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -6, 0, 14 }, RightHip = { 40, 0, 38 }, RightKnee = { -18, 0, 0 }, LeftKnee = { -30, 0, 0 }, Waist = { -6, -14, 0 }, haut = -0.3 } }, { 0.34, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -6, 0, -8 }, LeftHip = { 48, 0, 22 }, LeftKnee = { -35, 0, 0 }, RightKnee = { -28, 0, 0 }, haut = -0.25 } }, { 0.46, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -6, 0, -14 }, LeftHip = { 40, 0, -38 }, LeftKnee = { -18, 0, 0 }, RightKnee = { -30, 0, 0 }, Waist = { -6, 14, 0 }, haut = -0.3 } } },
	Croqueta = { 0.36, { 0.09, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -8, 0, -10 }, RightHip = { 26, 0, -24 }, RightKnee = { -20, 0, 0 }, LeftHip = { 4, 0, -16 }, LeftKnee = { -38, 0, 0 }, haut = -0.3 } }, { 0.22, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -8, 0, 12 }, LeftHip = { 28, 0, 16 }, LeftKnee = { -15, 0, 0 }, RightHip = { -10, 0, 20 }, RightKnee = { -45, 0, 0 }, haut = -0.28 } } },
	Rateau = { 0.5, { 0.12, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { 4, 0, 0 }, RightHip = { 62, 0, 0 }, RightKnee = { -60, 0, 0 }, LeftKnee = { -25, 0, 0 }, haut = -0.2 } }, { 0.28, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -6, 0, 0 }, RightHip = { -22, 0, 0 }, RightKnee = { -55, 0, 0 }, LeftKnee = { -35, 0, 0 }, haut = -0.35 } } },
	FeinteFrappe = { 0.62, { 0.16, { Root = { 8, 0, 0 }, Waist = { 8, -26, 0 }, RightHip = { -58, 0, 0 }, RightKnee = { -80, 0, 0 }, LeftKnee = { -20, 0, 0 }, LeftShoulder = { 45, 0, -65 }, RightShoulder = { -45, 0, 25 } } }, { 0.32, { Root = { 4, 0, 0 }, Waist = { -10, 10, 0 }, RightHip = { 30, 0, 0 }, RightKnee = { -70, 0, 0 }, LeftKnee = { -25, 0, 0 }, LeftShoulder = { -10, 0, -50 }, RightShoulder = { 25, 0, 25 }, haut = -0.2 } }, { 0.46, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -8, -35, -18 }, RightHip = { 20, 0, 22 }, RightKnee = { -40, 0, 0 }, LeftKnee = { -38, 0, 0 }, haut = -0.35 } } },
	PetitPont = { 0.48, { 0.1, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -6, 0, 0 }, RightHip = { -26, 0, 0 }, RightKnee = { -50, 0, 0 }, haut = -0.1 } }, { 0.2, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { 4, 0, 0 }, RightHip = { 46, 24, 0 }, RightKnee = { -6, 0, 0 }, LeftKnee = { -22, 0, 0 }, haut = -0.15 } }, { 0.36, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -14, 18, -14 }, RightHip = { 20, 0, 0 }, LeftHip = { -30, 0, 0 }, LeftKnee = { -40, 0, 0 } } } },
	Virgule = { 0.42, { 0.09, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -6, 0, 16 }, Waist = { -4, -18, 0 }, RightHip = { 34, 0, 40 }, RightKnee = { -22, 0, 0 }, LeftKnee = { -34, 0, 0 }, haut = -0.32 } }, { 0.2, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -8, -22, -24 }, Waist = { -4, 20, 0 }, RightHip = { 38, 0, -24 }, RightKnee = { -16, 0, 0 }, LeftKnee = { -40, 0, 0 }, haut = -0.4 } }, { 0.32, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -12, -10, -10 }, LeftHip = { 36, 0, 0 }, LeftKnee = { -50, 0, 0 } } } },
	GrandPont = { 0.56, { 0.12, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { 4, 0, 0 }, RightHip = { 58, 0, 0 }, RightKnee = { -10, 0, 0 }, LeftKnee = { -20, 0, 0 } } }, { 0.28, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -22, 0, -8 }, RightHip = { -30, 0, 0 }, RightKnee = { -60, 0, 0 }, LeftHip = { 60, 0, 0 }, LeftKnee = { -60, 0, 0 } } }, { 0.44, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -22, 0, 0 }, RightHip = { 60, 0, 0 }, RightKnee = { -60, 0, 0 }, LeftHip = { -30, 0, 0 }, LeftKnee = { -50, 0, 0 } } } },
	Sombrero = { 0.7, { 0.12, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { 6, 0, 0 }, RightHip = { 20, 0, 0 }, RightKnee = { -20, 0, 0 }, LeftKnee = { -30, 0, 0 }, haut = -0.25 } }, { 0.24, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { 10, 0, 0 }, RightHip = { 82, 0, 0 }, RightKnee = { -25, 0, 0 }, LeftKnee = { -12, 0, 0 }, Neck = { 18, 0, 0 }, haut = 0.15 } }, { 0.5, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -12, -40, 0 }, Neck = { 26, 0, 0 }, LeftHip = { 40, 0, 0 }, LeftKnee = { -45, 0, 0 }, RightKnee = { -25, 0, 0 } } } },
	Toupie = { 0.8, { 0.2, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -8, -190, -8 }, RightHip = { 24, 0, 0 }, RightKnee = { -50, 0, 0 }, LeftKnee = { -30, 0, 0 }, haut = -0.35 } }, { 0.4, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -10, -370, 8 }, LeftHip = { 24, 0, 0 }, LeftKnee = { -50, 0, 0 }, RightKnee = { -30, 0, 0 }, haut = -0.35 } }, { 0.6, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -8, -560, -8 }, RightHip = { 24, 0, 0 }, RightKnee = { -50, 0, 0 }, LeftKnee = { -30, 0, 0 }, haut = -0.3 } }, { 0.79, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { 0, -720, 0 } } } },
	ArcEnCiel = { 0.78, { 0.12, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -10, 0, 0 }, RightHip = { 30, 0, 0 }, RightKnee = { -20, 0, 0 }, LeftHip = { -12, 0, 0 }, LeftKnee = { -25, 0, 0 }, haut = -0.2 } }, { 0.28, { RightShoulder = { -40, 0, 55 }, LeftShoulder = { -40, 0, -55 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -26, 0, 0 }, Waist = { -10, 0, 0 }, RightHip = { -20, 0, 0 }, RightKnee = { -115, 0, 0 }, LeftHip = { -10, 0, 0 }, LeftKnee = { -105, 0, 0 }, haut = 1 } }, { 0.52, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -12, 0, 0 }, Neck = { 24, 0, 0 }, RightHip = { 40, 0, 0 }, RightKnee = { -40, 0, 0 } } } },
	-- Frappes et passes spéciales
	Puissant = { 0.95, { 0.16, { RightHip = { -78, 0, 8 }, RightKnee = { -105, 0, 0 }, LeftKnee = { -22, 0, 0 }, Waist = { 16, -34, 0 }, LeftShoulder = { 70, 0, -80 }, RightShoulder = { -62, 0, 40 }, Root = { 14, 0, 6 } } }, { 0.3, { RightHip = { 104, 0, 0 }, RightKnee = { -4, 0, 0 }, Waist = { -30, 38, 0 }, LeftShoulder = { -52, 0, -62 }, RightShoulder = { 74, 0, 34 }, Root = { 14, 0, 4 }, haut = 0.3 } }, { 0.55, { RightHip = { 72, 0, 0 }, RightKnee = { -20, 0, 0 }, Waist = { -22, 26, 0 }, LeftShoulder = { -40, 0, -50 }, RightShoulder = { 50, 0, 40 }, Root = { -8, 0, 0 }, haut = 0.2 } } },
	Enroule = { 0.7, { 0.12, { RightHip = { -42, 30, 18 }, RightKnee = { -70, 0, 0 }, Waist = { 6, -26, 0 }, LeftShoulder = { 30, 0, -74 }, RightShoulder = { -30, 0, 34 }, Root = { 2, 0, 14 } } }, { 0.26, { RightHip = { 62, 48, -18 }, RightKnee = { -14, 0, 0 }, Waist = { -10, 30, 0 }, LeftShoulder = { -20, 0, -70 }, RightShoulder = { 30, 0, 44 }, Root = { 4, 14, 12 }, haut = 0.15 } } },
	Trivela = { 0.7, { 0.12, { RightHip = { -46, -25, -12 }, RightKnee = { -80, 0, 0 }, Waist = { 8, -14, 0 }, LeftShoulder = { 40, 0, -60 }, RightShoulder = { -40, 0, 26 }, Root = { 4, 0, -10 } } }, { 0.26, { RightHip = { 70, -46, 24 }, RightKnee = { -10, 0, 0 }, Waist = { -14, -20, 0 }, LeftShoulder = { -30, 0, -60 }, RightShoulder = { 40, 0, 60 }, Root = { 6, -10, -12 }, haut = 0.25 } } },
	Pique = { 0.55, { 0.09, { RightHip = { -26, 0, 0 }, RightKnee = { -60, 0, 0 }, Waist = { 6, 0, 0 }, Root = { 6, 0, 0 } } }, { 0.2, { RightHip = { 38, 0, 0 }, RightKnee = { -46, 0, 0 }, Root = { 16, 0, 0 }, Waist = { 6, 0, 0 }, LeftShoulder = { -20, 0, -50 }, RightShoulder = { 20, 0, 50 } } } },
	Pointu = { 0.4, { 0.06, { RightHip = { -34, 0, 0 }, RightKnee = { -70, 0, 0 } } }, { 0.14, { RightHip = { 66, 0, 0 }, RightKnee = { -2, 0, 0 }, Waist = { -12, 8, 0 }, LeftShoulder = { -30, 0, -36 }, RightShoulder = { 34, 0, 24 } } } },
	RabonaTir = { 0.75, { 0.14, { RightHip = { -58, 0, -10 }, RightKnee = { -70, 0, 0 }, LeftHip = { 18, 0, 10 }, LeftKnee = { -26, 0, 0 }, Waist = { 0, 24, 0 }, LeftShoulder = { 50, 0, -76 }, RightShoulder = { -20, 0, 70 }, Root = { 0, 0, -16 } } }, { 0.3, { RightHip = { -14, 0, -52 }, RightKnee = { -34, 0, 0 }, LeftHip = { 26, 0, 14 }, LeftKnee = { -30, 0, 0 }, Waist = { 4, -26, 0 }, LeftShoulder = { 20, 0, -92 }, RightShoulder = { 30, 0, 84 }, Root = { 8, 0, -22 }, haut = -0.15 } } },
	Talonnade = { 0.5, { 0.09, { RightHip = { 40, 0, 0 }, RightKnee = { -20, 0, 0 }, Waist = { -6, 0, 0 } } }, { 0.2, { RightHip = { -34, 0, 0 }, RightKnee = { -72, 0, 0 }, Waist = { -14, -16, 0 }, LeftShoulder = { 36, 0, -36 }, RightShoulder = { -26, 0, 36 }, Neck = { 0, -30, 0 } } } },
	Ciseau = { 1.35, { 0.16, { Root = { 40, 0, 0 }, LeftHip = { 80, 0, 0 }, LeftKnee = { -40, 0, 0 }, RightHip = { 10, 0, 0 }, RightKnee = { -70, 0, 0 }, RightShoulder = { -40, 0, 70 }, LeftShoulder = { -40, 0, -70 }, haut = 1.6 } }, { 0.34, { Root = { 104, 0, 0 }, RightHip = { 88, 0, 0 }, RightKnee = { -6, 0, 0 }, LeftHip = { 14, 0, 0 }, LeftKnee = { -50, 0, 0 }, RightShoulder = { -60, 0, 60 }, LeftShoulder = { -60, 0, -60 }, haut = 2.7 } }, { 0.62, { Root = { 86, 0, 0 }, RightHip = { 40, 0, 0 }, RightKnee = { -40, 0, 0 }, LeftHip = { 30, 0, 0 }, LeftKnee = { -60, 0, 0 }, RightShoulder = { -50, 0, 40 }, LeftShoulder = { -50, 0, -40 }, haut = -1.7 } }, { 0.95, { Root = { 80, 0, 0 }, RightHip = { 50, 0, 0 }, RightKnee = { -60, 0, 0 }, LeftHip = { 40, 0, 0 }, LeftKnee = { -70, 0, 0 }, haut = -1.7 } } },
	-- Défense
	Epaule = { 0.5, { 0.12, { Root = { -8, 26, -26 }, Waist = { -6, 18, -8 }, RightShoulder = { 14, 0, -4 }, RightElbow = { 84, 0, 0 }, LeftShoulder = { 40, 0, -46 }, LeftElbow = { 40, 0, 0 }, RightHip = { 24, 0, 14 }, LeftKnee = { -38, 0, 0 }, haut = -0.2 } }, { 0.3, { Root = { -4, 16, -14 }, RightElbow = { 70, 0, 0 } } } },
	Interception = { 0.6, { 0.14, { Root = { -14, 0, 0 }, RightHip = { 78, 0, 10 }, RightKnee = { -4, 0, 0 }, LeftHip = { -34, 0, 0 }, LeftKnee = { -52, 0, 0 }, LeftShoulder = { 46, 0, -50 }, RightShoulder = { -44, 0, 44 }, haut = -0.8 } }, { 0.36, { Root = { -10, 0, 0 }, RightHip = { 70, 0, 8 }, RightKnee = { -10, 0, 0 }, LeftHip = { -26, 0, 0 }, LeftKnee = { -56, 0, 0 }, haut = -0.7 } } },
	Contre = { 0.8, { 0.12, { RightHip = { 26, 0, 44 }, LeftHip = { 14, 0, -34 }, RightKnee = { -14, 0, 0 }, LeftKnee = { -30, 0, 0 }, RightShoulder = { -36, 0, 10 }, LeftShoulder = { -36, 0, -10 }, RightElbow = { 60, 0, 0 }, LeftElbow = { 60, 0, 0 }, Waist = { -8, 0, 0 }, haut = -0.75 } }, { 0.6, { RightHip = { 26, 0, 44 }, LeftHip = { 14, 0, -34 }, RightKnee = { -14, 0, 0 }, LeftKnee = { -30, 0, 0 }, RightShoulder = { -36, 0, 10 }, LeftShoulder = { -36, 0, -10 }, haut = -0.75 } } },
	Boxer = { 0.75, { 0.12, { RightShoulder = { 120, 0, 0 }, LeftShoulder = { 120, 0, 0 }, RightElbow = { 90, 0, 0 }, LeftElbow = { 90, 0, 0 }, RightKnee = { -50, 0, 0 }, haut = 0.8 } }, { 0.26, { RightShoulder = { 158, 0, -8 }, LeftShoulder = { 158, 0, 8 }, RightElbow = { 4, 0, 0 }, LeftElbow = { 4, 0, 0 }, RightKnee = { -60, 0, 0 }, RightHip = { 40, 0, 0 }, haut = 2.4 } }, { 0.45, { RightShoulder = { 150, 0, -8 }, LeftShoulder = { 150, 0, 8 }, haut = 1.4 } } },
	Parade = { 0.8, { 0.1, { RightHip = { 40, 0, 62 }, RightKnee = { -4, 0, 0 }, LeftHip = { 20, 0, -10 }, LeftKnee = { -96, 0, 0 }, RightShoulder = { 20, 0, 74 }, LeftShoulder = { 20, 0, -74 }, haut = -1.15 } }, { 0.55, { RightHip = { 40, 0, 62 }, LeftHip = { 20, 0, -10 }, LeftKnee = { -96, 0, 0 }, RightShoulder = { 20, 0, 74 }, LeftShoulder = { 20, 0, -74 }, haut = -1.15 } } },
	-- Nouveaux dribbles
	Rabona = { 0.6, { 0.14, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -4, 0, 12 }, RightHip = { -48, 0, -14 }, RightKnee = { -64, 0, 0 }, LeftKnee = { -30, 0, 0 }, Waist = { 0, 20, 0 }, haut = -0.2 } }, { 0.28, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -2, 0, -16 }, RightHip = { -12, 0, -50 }, RightKnee = { -40, 0, 0 }, LeftHip = { 22, 0, 12 }, LeftKnee = { -36, 0, 0 }, Waist = { 2, -22, 0 }, haut = -0.25 } }, { 0.42, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -10, 0, -10 }, RightHip = { 30, 0, 24 }, LeftKnee = { -40, 0, 0 }, haut = -0.2 } } },
	FeinteCorps = { 0.46, { 0.13, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -8, 0, 26 }, Waist = { -6, 24, 12 }, Neck = { 0, 20, 0 }, LeftHip = { 14, 0, -26 }, LeftKnee = { -46, 0, 0 }, haut = -0.5 } }, { 0.3, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -14, 0, -20 }, Waist = { -6, -18, -8 }, RightHip = { 36, 0, 18 }, LeftKnee = { -30, 0, 0 }, haut = -0.25 } } },
	Elastico = { 0.5, { 0.1, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -6, 0, -14 }, RightHip = { 40, 0, 46 }, RightKnee = { -16, 0, 0 }, LeftKnee = { -40, 0, 0 }, haut = -0.35 } }, { 0.2, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -6, 0, 18 }, RightHip = { 46, 0, -30 }, RightKnee = { -20, 0, 0 }, LeftKnee = { -44, 0, 0 }, Waist = { -4, -20, 0 }, haut = -0.4 } }, { 0.34, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -16, 0, 14 }, LeftHip = { 50, 0, -10 }, LeftKnee = { -40, 0, 0 }, RightHip = { -24, 0, 0 } } } },
	Talon = { 0.56, { 0.12, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -10, 0, 0 }, RightHip = { 44, 0, -10 }, RightKnee = { -20, 0, 0 }, LeftKnee = { -30, 0, 0 } } }, { 0.24, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -20, 0, 0 }, RightHip = { -40, 0, -16 }, RightKnee = { -96, 0, 0 }, LeftHip = { 30, 0, 0 }, LeftKnee = { -40, 0, 0 }, haut = 0.2 } }, { 0.4, { RightShoulder = { -10, 0, 42 }, LeftShoulder = { 20, 0, -42 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { -18, 0, 0 }, LeftHip = { -30, 0, 0 }, RightHip = { 56, 0, 0 }, RightKnee = { -50, 0, 0 } } } },
	-- Le défenseur dans le vent, le fautif qui proteste
	Trompe = { 0.95, { 0.18, { Root = { -4, 0, 28 }, RightHip = { 10, 0, 30 }, LeftHip = { 20, 0, 14 }, LeftKnee = { -50, 0, 0 }, RightShoulder = { 30, 0, 95 }, LeftShoulder = { -20, 0, -60 }, haut = -0.5 } }, { 0.45, { Root = { -30, 0, 20 }, RightHip = { 40, 0, 14 }, RightKnee = { -80, 0, 0 }, LeftHip = { -10, 0, 0 }, LeftKnee = { -70, 0, 0 }, RightShoulder = { 80, 0, 30 }, LeftShoulder = { 60, 0, -30 }, haut = -1.1 } }, { 0.75, { Root = { -14, 0, 6 }, RightHip = { 20, 0, 0 }, RightKnee = { -50, 0, 0 }, LeftKnee = { -40, 0, 0 }, haut = -0.5 } } },
	Proteste = { 2.4, { 0.3, { RightShoulder = { 38, 0, 52 }, LeftShoulder = { 38, 0, -52 }, RightElbow = { 62, 0, 0 }, LeftElbow = { 62, 0, 0 }, Neck = { 8, -14, 0 } } }, { 1, { RightShoulder = { 52, 0, 40 }, LeftShoulder = { 52, 0, -40 }, RightElbow = { 80, 0, 0 }, LeftElbow = { 80, 0, 0 }, Neck = { 4, 16, 0 } } }, { 1.7, { RightShoulder = { 148, 0, -32 }, LeftShoulder = { 148, 0, 32 }, RightElbow = { 95, 0, 0 }, LeftElbow = { 95, 0, 0 }, Neck = { -24, 0, 0 } } }, { 2.1, { RightShoulder = { 148, 0, -32 }, LeftShoulder = { 148, 0, 32 }, RightElbow = { 95, 0, 0 }, LeftElbow = { 95, 0, 0 }, Neck = { -26, 0, 0 } } } },
	-- L'arbitre
	Montre = { 1.8, { 0.22, { LeftShoulder = { 78, 0, 28 }, LeftElbow = { 112, 0, 0 }, RightShoulder = { 96, 0, 6 }, Waist = { 0, -10, 0 } } }, { 1.4, { LeftShoulder = { 78, 0, 28 }, LeftElbow = { 112, 0, 0 }, RightShoulder = { 96, 0, 6 }, Waist = { 0, -10, 0 } } } },
	MontrePoint = { 2.2, { 0.22, { LeftShoulder = { 78, 0, 28 }, LeftElbow = { 112, 0, 0 }, RightShoulder = { 58, 0, 4 }, Waist = { -10, -10, 0 } } }, { 0.6, { RightShoulder = { 48, 0, 4 }, Waist = { -12, -8, 0 } } }, { 0.9, { RightShoulder = { 62, 0, 4 }, Waist = { -10, -8, 0 } } }, { 1.9, { RightShoulder = { 56, 0, 4 }, Waist = { -10, -8, 0 } } } },
	Avantage = { 1.9, { 0.25, { RightShoulder = { 48, 0, 16 }, LeftShoulder = { 48, 0, -16 } } }, { 0.7, { RightShoulder = { 102, 0, 14 }, LeftShoulder = { 102, 0, -14 }, Waist = { 6, 0, 0 } } }, { 1.1, { RightShoulder = { 60, 0, 16 }, LeftShoulder = { 60, 0, -16 } } }, { 1.6, { RightShoulder = { 104, 0, 14 }, LeftShoulder = { 104, 0, -14 }, Waist = { 6, 0, 0 } } } },
	Carton = { 2.6, { 0.3, { RightShoulder = { 20, 0, 20 }, RightElbow = { 95, 0, 0 }, Waist = { -8, -8, 0 } } }, { 0.6, { RightShoulder = { 172, 0, 8 }, RightElbow = { 6, 0, 0 }, Neck = { 4, 0, 0 } } }, { 2.2, { RightShoulder = { 172, 0, 8 }, RightElbow = { 6, 0, 0 }, Neck = { 4, 0, 0 } } } },
	Video = { 3, { 0.3, { RightShoulder = { 100, 0, 30 }, LeftShoulder = { 100, 0, -30 } } }, { 0.7, { RightShoulder = { 70, 0, 34 }, LeftShoulder = { 70, 0, -34 } } }, { 1, { RightShoulder = { 72, 0, -6 }, LeftShoulder = { 72, 0, 6 } } }, { 1.4, { RightShoulder = { 78, 0, 20 }, RightElbow = { 112, 0, 0 } } }, { 2.7, { RightShoulder = { 78, 0, 20 }, RightElbow = { 112, 0, 0 } } } },
	HorsJeu = { 2.2, { 0.25, { RightShoulder = { 60, 0, 10 } } }, { 0.6, { RightShoulder = { 174, 0, 4 }, LeftShoulder = { 78, 0, 28 }, LeftElbow = { 112, 0, 0 } } }, { 1.8, { RightShoulder = { 174, 0, 4 } } } },
	Siffle = { 1.2, { 0.16, { RightShoulder = { 72, 0, -34 }, RightElbow = { 122, 0, 0 }, Neck = { -4, 0, 0 }, LeftShoulder = { 6, 0, -10 } } }, { 0.85, { RightShoulder = { 74, 0, -34 }, RightElbow = { 122, 0, 0 }, Neck = { -6, 0, 0 }, Waist = { -4, 0, 0 } } } },
	Calme = { 2.2, { 0.25, { RightShoulder = { 82, 0, 16 }, LeftShoulder = { 82, 0, -16 } } }, { 0.7, { RightShoulder = { 52, 0, 20 }, LeftShoulder = { 52, 0, -20 }, Neck = { -6, 0, 0 } } }, { 1.15, { RightShoulder = { 82, 0, 16 }, LeftShoulder = { 82, 0, -16 } } }, { 1.7, { RightShoulder = { 50, 0, 20 }, LeftShoulder = { 50, 0, -20 }, Neck = { -6, 0, 0 } } } },
	-- Ce que l'arbitre doit démasquer : le plongeon exagéré, le bras écarté ou collé au corps
	Plonge = { 1.7, { 0.16, { Root = { -14, 0, 0 }, Waist = { 16, 0, 0 }, RightShoulder = { 165, 0, 32 }, LeftShoulder = { 165, 0, -32 }, RightKnee = { -70, 0, 0 }, LeftKnee = { -70, 0, 0 }, haut = 0.5 } }, { 0.42, { Root = { -72, 0, 0 }, RightShoulder = { 160, 0, 30 }, LeftShoulder = { 160, 0, -30 }, RightKnee = { -60, 0, 0 }, LeftKnee = { -40, 0, 0 }, haut = -1.2 } }, { 1.3, { Root = { -80, 0, 24 }, RightShoulder = { 120, 0, 10 }, LeftShoulder = { 60, 0, -20 }, LeftHip = { 60, 0, 0 }, LeftKnee = { -100, 0, 0 }, haut = -1.65 } } },
	MainLoin = { 0.8, { 0.1, { RightShoulder = { 24, 0, 96 }, LeftShoulder = { 24, 0, -96 }, RightHip = { 16, 0, 20 }, LeftHip = { 10, 0, -20 } } }, { 0.55, { RightShoulder = { 10, 0, 84 }, LeftShoulder = { 10, 0, -84 }, RightHip = { 16, 0, 20 }, LeftHip = { 10, 0, -20 } } } },
	MainCorps = { 0.8, { 0.1, { RightShoulder = { 8, 0, -6 }, LeftShoulder = { 8, 0, 6 }, RightElbow = { 70, 0, 0 }, LeftElbow = { 70, 0, 0 }, Waist = { 0, 24, 0 }, Neck = { -10, -14, 0 } } }, { 0.55, { RightShoulder = { 8, 0, -6 }, LeftShoulder = { 8, 0, 6 }, RightElbow = { 70, 0, 0 }, LeftElbow = { 70, 0, 0 }, Waist = { 0, 24, 0 } } } },
	-- Célébrations
	Bras = { 5, { 0.3, { RightShoulder = { 168, 0, 24 }, LeftShoulder = { 168, 0, -24 }, Neck = { 16, 0, 0 }, haut = 0.6 } }, { 1.2, { RightShoulder = { 150, 0, 44 }, LeftShoulder = { 150, 0, -44 }, haut = 0 } }, { 1.6, { RightShoulder = { 172, 0, 20 }, LeftShoulder = { 172, 0, -20 }, haut = 1 } }, { 2.4, { RightShoulder = { 150, 0, 44 }, LeftShoulder = { 150, 0, -44 }, haut = 0 } }, { 2.8, { RightShoulder = { 172, 0, 20 }, LeftShoulder = { 172, 0, -20 }, haut = 1 } }, { 4.4, { RightShoulder = { 150, 0, 44 }, LeftShoulder = { 150, 0, -44 } } } },
	Genoux = { 4.6, { 0.35, { Root = { 20, 0, 0 }, RightHip = { 18, 0, 0 }, LeftHip = { 18, 0, 0 }, RightKnee = { -112, 0, 0 }, LeftKnee = { -112, 0, 0 }, RightShoulder = { 60, 0, 75 }, LeftShoulder = { 60, 0, -75 }, Waist = { 14, 0, 0 }, Neck = { 12, 0, 0 }, haut = -1.15 } }, { 3.9, { Root = { 20, 0, 0 }, RightHip = { 18, 0, 0 }, LeftHip = { 18, 0, 0 }, RightKnee = { -112, 0, 0 }, LeftKnee = { -112, 0, 0 }, RightShoulder = { 150, 0, 50 }, LeftShoulder = { 150, 0, -50 }, Waist = { 18, 0, 0 }, Neck = { 16, 0, 0 }, haut = -1.15 } } },
	Avion = { 5, { 0.3, { RightShoulder = { 0, 0, 86 }, LeftShoulder = { 0, 0, -86 }, Root = { -14, 0, 16 } } }, { 1.4, { RightShoulder = { 0, 0, 86 }, LeftShoulder = { 0, 0, -86 }, Root = { -14, 0, -20 } } }, { 2.6, { RightShoulder = { 0, 0, 86 }, LeftShoulder = { 0, 0, -86 }, Root = { -14, 0, 20 } } }, { 4.2, { RightShoulder = { 0, 0, 86 }, LeftShoulder = { 0, 0, -86 }, Root = { -14, 0, -16 } } } },
	Salto = { 1.7, { 0.22, { RightKnee = { -60, 0, 0 }, LeftKnee = { -60, 0, 0 }, RightHip = { 45, 0, 0 }, LeftHip = { 45, 0, 0 }, haut = -0.9 } }, { 0.48, { Root = { 120, 0, 0 }, RightHip = { 80, 0, 0 }, LeftHip = { 80, 0, 0 }, RightKnee = { -100, 0, 0 }, LeftKnee = { -100, 0, 0 }, haut = 4.2 } }, { 0.72, { Root = { 270, 0, 0 }, RightHip = { 70, 0, 0 }, LeftHip = { 70, 0, 0 }, RightKnee = { -90, 0, 0 }, LeftKnee = { -90, 0, 0 }, haut = 3.6 } }, { 0.92, { Root = { 360, 0, 0 }, RightHip = { 40, 0, 0 }, LeftHip = { 40, 0, 0 }, RightKnee = { -60, 0, 0 }, LeftKnee = { -60, 0, 0 }, haut = -0.6 } }, { 1.2, { Root = { 360, 0, 0 }, RightShoulder = { 165, 0, 25 }, LeftShoulder = { 165, 0, -25 } } } },
	Roi = { 4.6, { 0.4, { RightShoulder = { 18, 0, 62 }, LeftShoulder = { 18, 0, -62 }, RightElbow = { 20, 0, 0 }, LeftElbow = { 20, 0, 0 }, Neck = { 14, 0, 0 }, Waist = { 8, 0, 0 } } }, { 3.8, { RightShoulder = { 24, 0, 70 }, LeftShoulder = { 24, 0, -70 }, Neck = { 18, 0, 0 }, Waist = { 10, 0, 0 } } } },
}
local MIROIR = {}
for _, n in { "Roulette", "Crochet", "Passement", "Croqueta", "Rateau", "FeinteFrappe", "PetitPont", "Virgule", "GrandPont", "Sombrero", "Toupie", "ArcEnCiel", "Trompe", "Rabona", "FeinteCorps", "Elastico", "Epaule", "Parade" } do
	MIROIR[n] = true
end
Gestes.Joies = { Bras = true, Genoux = true, Avion = true, Salto = true, Roi = true }
-- Une articulation bouge par C0 (Motor6D) ou par son attache (nouveaux avatars)
local function lire(j)
	if j:IsA("Motor6D") then
		return j.C0
	end
	return j.Attachment0 and j.Attachment0.CFrame
end
local function ecrire(j, cf)
	if j:IsA("Motor6D") then
		j.C0 = cf
	elseif j.Attachment0 then
		j.Attachment0.CFrame = cf
	end
end
local function trouver(m)
	local l = {}
	for nom, partie in ARTICULATIONS do
		local p = m:FindFirstChild(partie)
		local j = p and p:FindFirstChild(nom)
		local o = j and lire(j)
		if o then
			l[nom] = { j, j:GetAttribute("Repos") or o }
		end
	end
	return l
end
local corps = setmetatable({}, { __mode = "k" }) -- [modèle] = articulations, vitesse, foulée, geste en cours
local function connaitre(m)
	local e = corps[m]
	local taille = m:GetAttribute("Taille") or 1
	if not e or e.taille ~= taille then -- nouveau corps, ou corpulence changée
		local r = m:FindFirstChild("HumanoidRootPart")
		if not r then
			return nil
		end
		e = { taille = taille, joints = trouver(m), r = r, p = r.CFrame.Position, v = Vector3.zero, a = Vector3.zero, x = 0, z = 0, phase = math.random(), t = math.random() * 9, tete = 0, attente = 0, garde = 0, vu = 0 }
		corps[m] = e
	end
	return e
end
-- Oublie le geste en cours
function Gestes.redresser(m)
	local e = corps[m]
	if e then
		e.nom, e.sortie = nil, nil
	end
end
function Gestes.jouer(m, nom, sens)
	if not m or not (Gestes.Liste[nom] or nom == "Plongeon") then
		return
	end
	if Gestes.quand then
		Gestes.quand(m, nom)
	end
	local e = connaitre(m)
	if e then
		e.nom, e.debut, e.sens, e.sortie, e.attente = nom, os.clock(), sens, nil, 99
	end
end
local function doux(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- La pose au temps t : { articulation = { x, y, z }, haut = n }
function Gestes.pose(nom, t, cote)
	local g = Gestes.Liste[nom]
	if nom == "Plongeon" then
		if t > 1.35 then
			return nil
		end
		local k = doux(t / 0.2) * (1 - doux((t - 0.95) / 0.4))
		local vol = math.sin(math.clamp(t / 0.55, 0, 1) * math.pi) * 2.2
		return { Root = { 0, 0, -cote * 82 * k }, RightShoulder = { 0, 0, 165 * k }, LeftShoulder = { 0, 0, -165 * k }, RightHip = { 0, 0, 12 * k }, LeftHip = { 20 * k, 0, 0 }, LeftKnee = { -45 * k, 0, 0 }, haut = vol - k * 1.2 }
	end
	if not g or t > g[1] then
		return nil
	end
	local avant, apres = { 0, {} }, { g[1], {} }
	for i = 2, #g do
		if g[i][1] <= t then
			avant = g[i]
		else
			apres = g[i]
			break
		end
	end
	local u = doux((t - avant[1]) / math.max(0.01, apres[1] - avant[1]))
	local pose = { haut = (avant[2].haut or 0) * (1 - u) + (apres[2].haut or 0) * u }
	local fini = apres[1] == g[1]
	for _, source in { avant[2], apres[2] } do
		for nomJ in source do
			if nomJ ~= "haut" and not pose[nomJ] then
				local a, b = avant[2][nomJ] or { 0, 0, 0 }, apres[2][nomJ] or { 0, 0, 0 }
				if fini and nomJ == "Root" then -- un tour complet finit debout, sans revenir en arrière
					b = { math.round(a[1] / 360) * 360, math.round(a[2] / 360) * 360, 0 }
				end
				pose[nomJ] = { a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u }
			end
		end
	end
	if cote < 0 and MIROIR[nom] then -- le même geste vers la gauche
		local m = { haut = pose.haut }
		for n, a in pose do
			if n ~= "haut" then
				local autre = if string.sub(n, 1, 5) == "Right" then "Left" .. string.sub(n, 6) elseif string.sub(n, 1, 4) == "Left" then "Right" .. string.sub(n, 5) else n
				m[autre] = { a[1], -a[2], -a[3] }
			end
		end
		return m
	end
	return pose
end
local RAD = math.pi / 180
local JAMBES = { "RightHip", "LeftHip", "RightKnee", "LeftKnee", "RightAnkle", "LeftAnkle" }
local NUL = { 0, 0, 0 }
-- Pose complète : la course, puis le geste par-dessus, qui la remplace au lieu de s'y ajouter
local function meler(base, g, w)
	local jambes = false
	for _, n in JAMBES do
		jambes = jambes or g[n] ~= nil
	end
	for n in ARTICULATIONS do
		local a = g[n]
		if not a and jambes and table.find(JAMBES, n) then
			a = NUL
		end
		if a then
			local b = base[n] or NUL
			base[n] = { b[1] + (a[1] - b[1]) * w, b[2] + (a[2] - b[2]) * w, b[3] + (a[3] - b[3]) * w }
		end
	end
	local haut = g.haut or 0
	local libre = doux((math.abs(haut) - 0.35) / 0.4) -- saut, chute : la hauteur est voulue ; sinon les pieds touchent le sol
	local course = base.haut or 0
	local voulu = if jambes or libre > 0 then Allure.sol(base) * (1 - libre) + haut * libre else course
	return course + (voulu - course) * w
end
-- Anime un joueur ; `vise` : ce qu'il regarde, `loin` : on saute des images
function Gestes.vivre(m, dt, vise, loin, garde)
	local e = connaitre(m)
	if not e or dt <= 0 then
		return
	end
	e.attente += 1
	e.vu += dt
	if e.attente < (loin or 1) and not e.nom then
		return
	end
	dt, e.vu, e.attente = e.vu, 0, 0
	local cf = e.r.CFrame
	local d = (cf.Position - e.p) * Vector3.new(1, 0, 1)
	e.p = cf.Position
	if d.Magnitude > 3 + 60 * dt then -- replacé d'un coup
		e.v, e.a, d = Vector3.zero, Vector3.zero, Vector3.zero
	end
	local v = e.v:Lerp(d / dt, math.min(1, dt * 10))
	e.a = e.a:Lerp((v - e.v) / dt, math.min(1, dt * 5))
	e.v = v
	local allure = v.Magnitude / e.taille -- un grand fait de plus grands pas
	local l = cf:VectorToObjectSpace(v)
	local av, lat = 1, 0
	if allure > 0.6 then
		av, lat = -l.Z / allure, l.X / allure
	end
	local k = math.min(1, dt * 9) -- le sens de la course change en douceur, jamais d'une image à l'autre
	e.av, e.lat = (e.av or 1) + (av - (e.av or 1)) * k, (e.lat or 0) + (lat - (e.lat or 0)) * k
	local n = math.max(0.3, math.sqrt(e.av * e.av + e.lat * e.lat))
	av, lat = e.av / n, e.lat / n
	-- Il pivote sans avancer : petits pas sur place
	local rv = cf.RightVector
	local ro = e.rv or rv
	e.rv = rv
	local vire = math.abs(rv.X * ro.Z - rv.Z * ro.X) / dt
	e.place = (e.place or 0) + (math.clamp((vire - 0.8) / 2.5, 0, 1) * math.clamp(1 - allure / 3, 0, 1) - (e.place or 0)) * math.min(1, dt * 8)
	e.t += dt
	local avant = math.floor(e.phase * 2)
	e.phase += dt * math.max(allure / Allure.foulee(allure, av), e.place * 1.7)
	if Gestes.pas and not e.nom and allure > 3 and math.floor(e.phase * 2) ~= avant then
		Gestes.pas(m, allure, e.p) -- un pied se pose
	end
	e.garde += ((garde or 0) - e.garde) * math.min(1, dt * 5)
	-- Le poids du corps : on se penche dans les virages, en avant au démarrage, en arrière au freinage
	local ac = cf:VectorToObjectSpace(e.a)
	k = math.min(1, dt * 7)
	e.x += (math.clamp(ac.Z * 0.34, -13, 9) - e.x) * k
	e.z += (math.clamp(-ac.X * 0.42, -15, 15) - e.z) * k
	local pose = Allure.pose(allure, av, lat, e.phase, e.t, e.garde, e.x, e.z, e.place)
	-- Les yeux sur le ballon
	local angle = 0
	if vise then
		local q = cf:PointToObjectSpace(vise)
		angle = math.deg(math.atan2(-q.X, -q.Z))
		angle = if math.abs(angle) > 125 then 0 else math.clamp(angle, -58, 58)
	end
	e.tete += (angle - e.tete) * math.min(1, dt * 6)
	pose.Neck[2] += e.tete * 0.72
	pose.Waist[2] += e.tete * 0.2
	local haut
	if e.nom then
		local u = os.clock() - e.debut
		local g = Gestes.pose(e.nom, u, e.sens or 1)
		if g then
			e.dernier = g
			haut = meler(pose, g, doux(u / 0.1))
		else
			e.nom = nil
			if e.dernier then -- fin du geste : retour en douceur à la course
				for n, a in e.dernier do
					if n ~= "haut" then
						e.dernier[n] = { (a[1] + 180) % 360 - 180, (a[2] + 180) % 360 - 180, (a[3] + 180) % 360 - 180 }
					end
				end
				e.sortie, e.debut = e.dernier, os.clock()
			end
		end
	end
	if e.sortie then
		local w = 1 - doux((os.clock() - e.debut) / 0.24)
		if w > 0 then
			haut = meler(pose, e.sortie, w)
		else
			e.sortie = nil
		end
	end
	haut = haut or pose.haut
	for nom, j in e.joints do
		if not j[1].Parent then
			corps[m] = nil
			return
		end
		local a, o = pose[nom], j[2]
		if nom == "Root" then
			o += Vector3.new(0, haut * e.taille, 0)
		end
		ecrire(j[1], if a then o * CFrame.Angles(a[1] * RAD, a[2] * RAD, a[3] * RAD) else o)
	end
end
-- Pour les mannequins des menus : un geste seul, ou debout qui respire
function Gestes.montrer(nom, u, t)
	local pose = Allure.pose(0, 1, 0, 0, t, 0)
	local g = Gestes.pose(nom, u, 1)
	pose.haut = if g then meler(pose, g, doux(u / 0.08) * doux((Gestes.Liste[nom][1] - u) / 0.12)) else pose.haut
	return pose
end
-- Pose un geste par-dessus une pose de course (`w` : 0 à 1) ; la hauteur du bassin est recalculée
function Gestes.superposer(pose, g, w)
	pose.haut = if g then meler(pose, g, w or 1) else pose.haut
	return pose
end
-- Les animations toutes faites de Roblox ne doivent pas s'ajouter aux nôtres
function Gestes.taire(m)
	local h = m:FindFirstChildOfClass("Humanoid")
	local a = h and h:FindFirstChildOfClass("Animator")
	local s = m:FindFirstChild("Animate")
	if s and s:IsA("LocalScript") then
		s.Enabled = false
	end
	if a then
		pcall(function()
			for _, p in a:GetPlayingAnimationTracks() do
				p:Stop(0)
			end
		end)
	end
end
return Gestes
