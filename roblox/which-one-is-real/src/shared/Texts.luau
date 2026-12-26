--!strict
-- Tous les textes, en anglais et en français. Le serveur envoie des clés,
-- chaque joueur les voit dans sa langue.
local Texts = {}

export type Message = { k: string, [string]: any }

Texts.all = {
	["lobby.sub"] = { "The game is about to start…", "La partie va commencer…" },
	["lobby.rules"] = {
		"1. Memorize your friends' totems\n2. The lights go out: one of you is COPIED\n3. Question both. Throw out the fake one!",
		"1. Mémorise les totems de tes amis\n2. La lumière se coupe : l'un de vous est COPIÉ\n3. Interroge les deux. Jette le faux dehors !",
	},
	["night"] = { "NIGHT {n} — ", "NUIT {n} — " },
	["calm.title"] = { "WATCH YOUR FRIENDS", "OBSERVE TES AMIS" },
	["calm.sub"] = { "Remember their totem and where they are. Fix the generator.", "Retiens leur totem et où ils sont. Répare le générateur." },
	["calm2.title"] = { "{name} IS THE DOUBLE", "{name} EST LE DOUBLE" },
	["calm2.sub"] = { "It is spying on you before stealing a new face.", "Il vous espionne avant de voler un nouveau visage." },
	["role.double"] = {
		"You are THE DOUBLE. When the lights go out, you steal someone's face. Memorize everything!",
		"Tu es LE DOUBLE. À la coupure, tu voleras l'apparence de quelqu'un. Mémorise tout !",
	},
	["role.human"] = { "You are human. Soon, one of you will be copied…", "Tu es humain. Bientôt, l'un de vous sera copié…" },
	["blackout.title"] = { "BLACKOUT", "COUPURE DE COURANT" },
	["blackout.sub"] = { "Someone just stole a face.", "Quelqu'un vient de voler un visage." },
	["hunt.title"] = { "THERE ARE TWO {name}", "IL Y A DEUX {name}" },
	["hunt.sub"] = { "One of them is a monster. Never stay alone.", "L'un des deux est un monstre. Ne reste jamais seul." },
	["hunt.big"] = { "WHICH ONE IS REAL?", "LEQUEL EST LE VRAI ?" },
	["role.hunt.witness"] = { "Find out which {name} is real.", "Trouve lequel est le vrai {name}." },
	["role.hunt.double"] = {
		"You look like {name}. Eliminate ONE isolated player, then lie at the trial.",
		"Tu ressembles à {name}. Élimine UN joueur isolé, puis mens au procès.",
	},
	["role.hunt.target"] = { "Someone stole YOUR face. Prove you are the real one!", "Quelqu'un a volé TON visage. Prouve que tu es le vrai !" },
	["role.suspect"] = { "You are suspect {side}. Convince them you are real!", "Tu es le suspect {side}. Convaincs-les que tu es le vrai !" },
	["role.voter"] = { "Compare their answers with what YOU saw.", "Compare leurs réponses à ce que TU as vu." },
	["role.dead"] = { "💀 You are out. Watch what happens next…", "💀 Tu es éliminé. Regarde la suite…" },
	["question.title"] = { "THE INTERROGATION", "L'INTERROGATOIRE" },
	["q.totem"] = { "What was your totem before the blackout?", "Quel était ton totem avant la coupure ?" },
	["q.room"] = { "Which room were you in when the lights went out?", "Dans quelle pièce étais-tu quand la lumière s'est coupée ?" },
	["q.fuses"] = { "How many fuses have you placed so far?", "Combien de fusibles as-tu posés depuis le début ?" },
	["answers.card"] = { "{side} says: {answer}", "{side} répond : {answer}" },
	["silence"] = { "… (silence)", "… (silence)" },
	["vote.title"] = { "WHO IS THE DOUBLE?", "QUI EST LE DOUBLE ?" },
	["vote.sub"] = { "The chosen one is thrown out into the storm.", "Le choisi sera jeté dehors, dans la tempête." },
	["vote.side"] = { "{side} IS THE DOUBLE", "{side} EST LE DOUBLE" },
	["vote.skip"] = { "SKIP", "JE PASSE" },
	["reveal.chosen"] = { "THE GROUP CHOSE {side}", "LE GROUPE A CHOISI {side}" },
	["reveal.wait"] = { "It was…", "C'était…" },
	["reveal.none"] = { "NO MAJORITY", "PAS DE MAJORITÉ" },
	["reveal.none.sub"] = { "Nobody gets thrown out…", "Personne n'est jeté dehors…" },
	["reveal.none.end"] = { "THE DOUBLE WAS {name}", "LE DOUBLE ÉTAIT {name}" },
	["reveal.none.end.sub"] = { "It survives this night.", "Il survit à cette nuit." },
	["reveal.double"] = { "THE DOUBLE!", "LE DOUBLE !" },
	["reveal.double.sub"] = { "{name} is unmasked.", "{name} est démasqué." },
	["reveal.real"] = { "THE REAL {name}…", "LE VRAI {name}…" },
	["reveal.real.sub"] = { "You condemned an innocent.", "Vous avez condamné un innocent." },
	["end.title"] = { "GAME OVER", "FIN DE LA PARTIE" },
	["end.humans"] = { "HUMANS WIN", "LES HUMAINS GAGNENT" },
	["end.double"] = { "THE DOUBLE WINS", "LE DOUBLE GAGNE" },
	["end.escaped"] = { "The generator is running again!", "Le générateur est réparé !" },
	["end.was"] = { "The Double was {name}.", "Le Double était {name}." },
	["dead.big"] = { "YOU ARE DEAD", "TU ES MORT" },
	["toast.early"] = { "Too soon… wait until they split up.", "Trop tôt… attends qu'ils se séparent." },
	["toast.nobody"] = { "Nobody in range (the real one is untouchable).", "Personne à portée (le vrai est intouchable)." },
	["toast.scream"] = { "😱 A scream echoes through the cabin…", "😱 Un cri retentit dans le chalet…" },
	["toast.sabotage"] = { "⚡ The generator was sabotaged!", "⚡ Le générateur a été saboté !" },
	["toast.nofuse"] = { "You need a fuse (yellow light).", "Il te faut un fusible (lumière jaune)." },
	["toast.carry"] = { "Fuse in hand → go to the generator (Workshop)", "Fusible en main → va au générateur (Atelier)" },
	["toast.placed"] = { "✅ Fuse placed!", "✅ Fusible posé !" },
	["toast.rewards"] = { "+{coins} 🪙 earned!", "+{coins} 🪙 gagnées !" },
	["toast.poor"] = { "Not enough coins!", "Pas assez de pièces !" },
	["toast.nosave"] = { "⚠ Save unavailable: progress is temporary.", "⚠ Sauvegarde indisponible : progression temporaire." },
	["progress"] = { "⚙️ {fuses} / {needed} fuses", "⚙️ {fuses} / {needed} fusibles" },
	["btn.attack"] = { "🔪 ATTACK (F)", "🔪 ATTAQUER (F)" },
	["btn.attack.wait"] = { "🔪 READY IN {n}s", "🔪 PRÊT DANS {n} s" },
	["btn.sabotage"] = { "⚡ SABOTAGE (R)", "⚡ SABOTER (R)" },
	["btn.next"] = { "👁 NEXT PLAYER", "👁 JOUEUR SUIVANT" },
	["btn.shop"] = { "🛒 EFFECTS", "🛒 EFFETS" },
	["btn.invite"] = { "👥 INVITE", "👥 INVITER" },
	["shop.title"] = { "UNMASKING EFFECTS — {coins} 🪙", "EFFETS DE RÉVÉLATION — {coins} 🪙" },
	["shop.equipped"] = { "EQUIPPED", "ÉQUIPÉ" },
	["shop.equip"] = { "EQUIP", "ÉQUIPER" },
	["effect.none"] = { "None", "Aucun" },
	["effect.ghost"] = { "Ghost", "Fantôme" },
	["effect.fire"] = { "Hellfire", "Enfer" },
	["effect.frost"] = { "Frost", "Givre" },
	["effect.cursed"] = { "Cursed", "Maudit" },
	["effect.gold"] = { "Golden", "Doré" },
	["prompt.take"] = { "Take", "Prendre" },
	["prompt.fuse"] = { "Fuse", "Fusible" },
	["prompt.place"] = { "Place a fuse", "Poser un fusible" },
	["prompt.generator"] = { "Generator", "Générateur" },
	["living"] = { "Living room", "Salon" },
	["kitchen"] = { "Kitchen", "Cuisine" },
	["bedroom"] = { "Bedroom", "Chambre" },
	["workshop"] = { "Workshop", "Atelier" },
} :: { [string]: { string } }

-- `message` : une clé, une table { k = clé, ...valeurs }, ou un texte brut (pseudo, emoji)
function Texts.get(language: string, message: any): string
	local key = if type(message) == "table" then message.k else message
	local entry = Texts.all[key]
	if not entry then
		return tostring(key)
	end
	local text = if language == "fr" then entry[2] else entry[1]
	if type(message) == "table" then
		-- Fonction plutôt que table : les pseudos ne sont jamais interprétés
		text = string.gsub(text, "{(%w+)}", function(name)
			local value = message[name]
			return if value == nil then "{" .. name .. "}" else tostring(value)
		end)
	end
	return text
end

return Texts
