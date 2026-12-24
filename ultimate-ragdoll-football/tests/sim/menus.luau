--[[
	Menus : clique dans le menu principal et les fenêtres comme un joueur.
	Usage : lune run tests/sim/menus.luau
]]
local Sim = require("./roblox")
Sim.start({ studio = true })
Sim.run(0.5)
Sim.field = Sim.module("Config").Field
local player = Sim.addPlayer(-1, "Testeur")
local client = Sim.startClient(player)
Sim.run(3)
local UIKit = client.env.require(Sim.services.ReplicatedStorage.Modules.UIKit)
local gui = player.PlayerGui
local home = gui.MainMenu.Root.Overlay.Home
local failed = 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	print((ok and "OK    " or "ÉCHEC ") .. name, ok and "" or detail or "")
end
local function find(parent, text)
	for _, item in parent:GetDescendants() do
		if item:IsA("TextButton") and item.Text == text and item.Visible then
			return item
		end
	end
	return nil
end
local function click(parent, text)
	local item = find(parent, text)
	if item then
		Sim.click(item)
		Sim.run(0.5)
	end
	return item ~= nil
end
local function panel(guiName)
	return gui[guiName].Root.Panel
end

local shown = 0
for _, item in home:GetDescendants() do
	if item:IsA("TextButton") and item.Visible then
		shown += 1
	end
end
check("menu visible à l'arrivée, 10 boutons ou moins", home.Visible and shown <= 10, shown)

-- Chaque bouton ouvre sa fenêtre, efface le menu, et la croix le ramène
for label, guiName in
	{
		["JOUER"] = "PlayUI",
		["CARRIÈRE PRO"] = "CareerUI",
		["CLUB DE PROS"] = "ClubUI",
		["MISSIONS & PASS"] = "SeasonUI",
		["MON JOUEUR"] = "CharacterUI",
		["BOUTIQUE"] = "ShopUI",
		["PROFIL"] = "StatisticsUI",
		["RÉGLAGES"] = "SettingsUI",
	}
do
	click(home, label)
	check(label .. " : fenêtre seule à l'écran", panel(guiName).Visible and not home.Visible)
	click(panel(guiName), "✕")
	check(label .. " : retour au menu", not panel(guiName).Visible and home.Visible)
end

-- Raccourcis entre fenêtres voisines
click(home, "MON JOUEUR")
click(panel("CharacterUI"), "INVENTAIRE")
check("mon joueur → inventaire", panel("InventoryUI").Visible and not panel("CharacterUI").Visible)
click(home, "PROFIL")
click(panel("StatisticsUI"), "CLASSEMENT")
check("profil → classement", panel("LeaderboardUI").Visible and not home.Visible)
UIKit.closeAll()
Sim.run(0.5)
check("tout fermé : menu de retour", home.Visible)

-- JOUER → 5 contre 5 : sur le terrain, menu fermé
click(home, "JOUER")
Sim.click(panel("PlayUI"):FindFirstChild("QuickMatch", true))
Sim.run(4)
check("5 contre 5 : sur le terrain", player:GetAttribute("InGame") == true and player.Team ~= nil)
check("fenêtre et menu fermés", not panel("PlayUI").Visible and not gui.MainMenu.Root.Overlay.Visible)
local hud = gui.MatchHUD.Root
check("écran de match visible", hud.Visible)
local mine, lines = player.Team and player.Team:GetAttribute("TeamKey"), 0
for _, item in hud.Scoreboard:GetChildren() do
	if item.Name == "MyTeamLine" and item.Visible then
		lines += 1
		check("trait doré du bon côté", (item.AnchorPoint.X == 0) == (mine == "Home"))
	end
end
check("un seul trait doré", lines == 1, lines)

-- Pendant l'action : ni bouton de gardien ni texte sous le score
local state = Sim.services.ReplicatedStorage.MatchState
Sim.run(40, nil, function()
	return state:GetAttribute("State") == "Playing"
end)
Sim.run(0.5)
if state:GetAttribute("State") == "Playing" then
	check("en jeu : écran dégagé", not hud.KeeperButton.Visible and hud.Phase.Text == "", hud.Phase.Text)
end

-- MENU en match, puis reprise
Sim.press("URF_MainMenu")
Sim.run(0.5)
check("menu en match : REPRENDRE et QUITTER", find(home, "REPRENDRE") ~= nil and find(home, "QUITTER LE MATCH") ~= nil)
check("menu en match : écran de match caché", not hud.Visible)
click(home, "REPRENDRE")
check("reprise du match", hud.Visible and not gui.MainMenu.Root.Overlay.Visible)

-- Un autre mode depuis le menu (Studio : lancé sur place)
Sim.press("URF_MainMenu")
Sim.run(0.5)
click(home, "QUITTER LE MATCH")
Sim.run(2)
check("retour au vestiaire", player:GetAttribute("InGame") ~= true and home.Visible)
click(home, "JOUER")
Sim.click(panel("PlayUI"):FindFirstChild("Training", true))
Sim.run(8)
check(
	"face au but lancé",
	state:GetAttribute("ModeId") == "Training" and player:GetAttribute("InGame") == true,
	tostring(state:GetAttribute("ModeId"))
)
for _, problem in Sim.problems() do
	failed += 1
	print(problem)
end
print(failed == 0 and "MENUS OK" or failed .. " ÉCHEC(S)")
if failed > 0 then
	require("@lune/process").exit(1)
end
