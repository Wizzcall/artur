/**
 * MODE DÉMONSTRATION — utilisé lorsque aucune clé IA n'est configurée.
 * Les exercices de mathématiques sont générés par des algorithmes (réponses exactes, correction fiable).
 * Les autres matières utilisent une petite banque de questions rédigées à la main.
 * Les réponses du « professeur » sont des modèles pédagogiques génériques, signalés comme tels.
 */
import type { GeneratedExercise, GradeResult, AnalysisResult, RevisionSheetResult } from "./schemas";
import { normalizeText } from "@/lib/grading";

const rnd = (min: number, max: number) => Math.floor(Math.random() * (max - min + 1)) + min;
const pick = <T,>(a: T[]): T => a[Math.floor(Math.random() * a.length)];
const nonZero = (min: number, max: number) => {
  let v = 0;
  while (v === 0) v = rnd(min, max);
  return v;
};
const fr = (n: number) => String(Math.round(n * 100) / 100).replace(".", ",");
const gcd = (a: number, b: number): number => (b === 0 ? Math.abs(a) : gcd(b, a % b));

type Gen = (d: 1 | 2 | 3) => Omit<GeneratedExercise, "difficulty">;

const MATH: Record<string, Gen> = {
  equation: (d) => {
    const a = d === 1 ? rnd(2, 5) : nonZero(-9, 9) || 3;
    const x = d === 3 ? nonZero(-12, 12) : rnd(1, 10);
    const b = rnd(-15, 15);
    const c = a * x + b;
    const lhs = `${a}x ${b >= 0 ? "+" : "−"} ${Math.abs(b)}`;
    return {
      statement: `Résous l'équation suivante : ${lhs} = ${c}.\nDonne la valeur de x.`,
      skill: "Résoudre une équation du premier degré",
      answer_type: "number", choices: null, expected_answer: String(x), accepted_answers: [`x=${x}`], points: 2,
      hints: [
        "Commence par isoler le terme en x : que dois-tu faire avec le nombre qui est ajouté ou soustrait ?",
        `Soustrais ${b} aux deux membres : tu obtiens ${a}x = ${c - b}.`,
        `Divise maintenant les deux membres par ${a}.`,
      ],
      solution: `${lhs} = ${c}\n⇔ ${a}x = ${c} ${b >= 0 ? "−" : "+"} ${Math.abs(b)} = ${c - b}\n⇔ x = ${c - b} ÷ ${a} = ${x}.\nVérification : ${a} × ${x} ${b >= 0 ? "+" : "−"} ${Math.abs(b)} = ${c}. ✔`,
    };
  },
  fraction: (d) => {
    const b = rnd(2, d === 1 ? 6 : 9), dd = rnd(2, d === 1 ? 6 : 9);
    const a = rnd(1, b - 1 || 1), c = rnd(1, dd - 1 || 1);
    const op = d === 1 ? "+" : pick(["+", "×"]);
    let num = op === "+" ? a * dd + c * b : a * c;
    let den = b * dd;
    const g = gcd(num, den);
    num /= g; den /= g;
    const res = den === 1 ? String(num) : `${num}/${den}`;
    return {
      statement: `Calcule et donne le résultat sous forme de fraction irréductible : ${a}/${b} ${op} ${c}/${dd}.`,
      skill: op === "+" ? "Additionner des fractions" : "Multiplier des fractions",
      answer_type: "number", choices: null, expected_answer: res, accepted_answers: [], points: 2,
      hints: op === "+"
        ? ["Pour additionner deux fractions, il faut qu'elles aient le même dénominateur.", `Un dénominateur commun possible est ${b} × ${dd} = ${b * dd}.`, "Additionne les numérateurs puis simplifie la fraction obtenue."]
        : ["Pour multiplier deux fractions, on multiplie les numérateurs entre eux et les dénominateurs entre eux.", `Numérateur : ${a} × ${c}. Dénominateur : ${b} × ${dd}.`, "N'oublie pas de simplifier le résultat."],
      solution: op === "+"
        ? `${a}/${b} + ${c}/${dd} = ${a * dd}/${b * dd} + ${c * b}/${b * dd} = ${a * dd + c * b}/${b * dd} = ${res}.`
        : `${a}/${b} × ${c}/${dd} = ${a * c}/${b * dd} = ${res}.`,
    };
  },
  pourcentage: (d) => {
    const price = rnd(2, 20) * (d === 1 ? 10 : 5);
    const p = pick(d === 1 ? [10, 20, 50, 25] : [15, 30, 35, 40, 12]);
    const up = d === 3 && Math.random() < 0.5;
    const res = up ? price * (1 + p / 100) : price * (1 - p / 100);
    return {
      statement: `Un article coûte ${price} €. Son prix ${up ? "augmente" : "baisse"} de ${p} %.\nQuel est son nouveau prix (en euros) ?`,
      skill: "Appliquer un pourcentage d'évolution",
      answer_type: "number", choices: null, expected_answer: String(Math.round(res * 100) / 100), accepted_answers: [], points: 2,
      hints: [`Calcule d'abord ${p} % de ${price} €.`, `${p} % de ${price} = ${price} × ${p} ÷ 100 = ${fr((price * p) / 100)} €.`, up ? "Ajoute ce montant au prix initial." : "Retire ce montant au prix initial."],
      solution: `${p} % de ${price} € = ${fr((price * p) / 100)} €.\nNouveau prix = ${price} ${up ? "+" : "−"} ${fr((price * p) / 100)} = ${fr(res)} €.\nAutre méthode : ${price} × ${fr(up ? 1 + p / 100 : 1 - p / 100)} = ${fr(res)} €.`,
    };
  },
  pythagore: (d) => {
    const k = rnd(1, d === 1 ? 3 : 6);
    const [a, b, c] = pick([[3, 4, 5], [6, 8, 10], [5, 12, 13], [8, 15, 17]]).map((x) => x * k);
    const findHyp = d < 3 || Math.random() < 0.5;
    return {
      statement: findHyp
        ? `ABC est un triangle rectangle en A avec AB = ${a} cm et AC = ${b} cm.\nCalcule la longueur BC (en cm).`
        : `ABC est un triangle rectangle en A avec BC = ${c} cm et AB = ${a} cm.\nCalcule la longueur AC (en cm).`,
      skill: "Calculer une longueur avec le théorème de Pythagore",
      answer_type: "number", choices: null, expected_answer: String(findHyp ? c : b), accepted_answers: [], points: 3,
      hints: ["Quel est le côté le plus long d'un triangle rectangle ? C'est l'hypoténuse, opposée à l'angle droit.", "Théorème de Pythagore : BC² = AB² + AC².", findHyp ? `BC² = ${a}² + ${b}² = ${a * a + b * b}. Il reste à prendre la racine carrée.` : `AC² = BC² − AB² = ${c * c} − ${a * a} = ${b * b}.`],
      solution: findHyp
        ? `Le triangle est rectangle en A, donc d'après le théorème de Pythagore :\nBC² = AB² + AC² = ${a * a} + ${b * b} = ${c * c}\nBC = √${c * c} = ${c} cm.`
        : `D'après le théorème de Pythagore : BC² = AB² + AC², donc AC² = BC² − AB² = ${c * c} − ${a * a} = ${b * b}\nAC = √${b * b} = ${b} cm.`,
    };
  },
  proportionnalite: (d) => {
    const n = rnd(2, 6), unit = rnd(2, 9) * (d === 1 ? 1 : 0.5), m = rnd(7, 15);
    const total = n * unit, res = m * unit;
    return {
      statement: `${n} cahiers coûtent ${fr(total)} €. Le prix est proportionnel au nombre de cahiers.\nCombien coûtent ${m} cahiers (en euros) ?`,
      skill: "Résoudre un problème de proportionnalité",
      answer_type: "number", choices: null, expected_answer: String(res), accepted_answers: [], points: 2,
      hints: ["Cherche d'abord le prix d'un seul cahier.", `Prix d'un cahier : ${fr(total)} ÷ ${n} = ${fr(unit)} €.`, `Multiplie ce prix unitaire par ${m}.`],
      solution: `Prix unitaire : ${fr(total)} ÷ ${n} = ${fr(unit)} €.\n${m} cahiers coûtent ${m} × ${fr(unit)} = ${fr(res)} €.`,
    };
  },
  probabilite: (d) => {
    const r = rnd(1, 8), b = rnd(1, 8), v = d === 1 ? 0 : rnd(1, 5);
    const tot = r + b + v, g = gcd(r, tot);
    const res = `${r / g}/${tot / g}`;
    return {
      statement: `Une urne contient ${r} boules rouges, ${b} boules bleues${v ? ` et ${v} boules vertes` : ""}, indiscernables au toucher. On tire une boule au hasard.\nQuelle est la probabilité de tirer une boule rouge ? (fraction irréductible)`,
      skill: "Calculer une probabilité dans une situation d'équiprobabilité",
      answer_type: "number", choices: null, expected_answer: res, accepted_answers: [], points: 2,
      hints: ["Combien y a-t-il de boules au total ?", `Il y a ${tot} boules en tout, dont ${r} rouges.`, "Probabilité = nombre de cas favorables ÷ nombre de cas possibles."],
      solution: `Il y a ${tot} issues équiprobables, dont ${r} favorables.\nP(rouge) = ${r}/${tot}${g > 1 ? ` = ${res}` : ""}.`,
    };
  },
  fonction: (d) => {
    const a = nonZero(-5, 5), b = rnd(-9, 9), x = d === 1 ? rnd(0, 5) : rnd(-6, 6);
    const res = a * x + b;
    return {
      statement: `On considère la fonction affine f définie par f(x) = ${a}x ${b >= 0 ? "+" : "−"} ${Math.abs(b)}.\nCalcule l'image de ${x} par f.`,
      skill: "Calculer l'image d'un nombre par une fonction",
      answer_type: "number", choices: null, expected_answer: String(res), accepted_answers: [], points: 2,
      hints: ["L'image de a par f, c'est f(a) : on remplace x par a dans l'expression.", `Remplace x par ${x} : f(${x}) = ${a} × (${x}) ${b >= 0 ? "+" : "−"} ${Math.abs(b)}.`, "Attention aux règles des signes pour la multiplication."],
      solution: `f(${x}) = ${a} × (${x}) ${b >= 0 ? "+" : "−"} ${Math.abs(b)} = ${a * x} ${b >= 0 ? "+" : "−"} ${Math.abs(b)} = ${res}.\nL'image de ${x} par f est ${res}.`,
    };
  },
  puissance: () => {
    const a = rnd(2, 9), b = rnd(2, 9), base = pick([2, 3, 5, 10]);
    return {
      statement: `Écris sous la forme d'une seule puissance de ${base} : ${base}^${a} × ${base}^${b}.\nDonne uniquement l'exposant.`,
      skill: "Utiliser les règles de calcul sur les puissances",
      answer_type: "number", choices: null, expected_answer: String(a + b), accepted_answers: [], points: 1,
      hints: ["Quand on multiplie deux puissances d'un même nombre, que fait-on des exposants ?", "aⁿ × aᵐ = aⁿ⁺ᵐ.", `Additionne ${a} et ${b}.`],
      solution: `${base}^${a} × ${base}^${b} = ${base}^(${a}+${b}) = ${base}^${a + b}. L'exposant est ${a + b}.`,
    };
  },
  discriminant: () => {
    const x1 = rnd(-6, 6), x2 = rnd(-6, 6);
    const b = -(x1 + x2), c = x1 * x2;
    const delta = b * b - 4 * c;
    return {
      statement: `Calcule le discriminant Δ du trinôme x² ${b >= 0 ? "+" : "−"} ${Math.abs(b)}x ${c >= 0 ? "+" : "−"} ${Math.abs(c)}.`,
      skill: "Calculer le discriminant d'un trinôme",
      answer_type: "number", choices: null, expected_answer: String(delta), accepted_answers: [], points: 2,
      hints: ["Pour ax² + bx + c, Δ = b² − 4ac.", `Ici a = 1, b = ${b}, c = ${c}.`, `Calcule (${b})² puis retranche 4 × 1 × (${c}).`],
      solution: `Δ = b² − 4ac = (${b})² − 4 × 1 × (${c}) = ${b * b} ${-4 * c >= 0 ? "+" : "−"} ${Math.abs(4 * c)} = ${delta}.\n${delta > 0 ? "Δ > 0 : deux racines réelles distinctes." : delta === 0 ? "Δ = 0 : une racine double." : "Δ < 0 : pas de racine réelle."}`,
    };
  },
  relatifs: (d) => {
    const a = rnd(-15, 15), b = rnd(-15, 15), c = rnd(-15, 15);
    const res = d === 1 ? a + b : a - b + c;
    const p = (n: number) => (n < 0 ? `(${n})` : String(n));
    return {
      statement: d === 1 ? `Calcule : ${p(a)} + ${p(b)}.` : `Calcule : ${p(a)} − ${p(b)} + ${p(c)}.`,
      skill: "Calculer avec des nombres relatifs",
      answer_type: "number", choices: null, expected_answer: String(res), accepted_answers: [], points: 1,
      hints: ["Soustraire un nombre revient à additionner son opposé.", "Regroupe les nombres positifs d'un côté et les négatifs de l'autre.", "Fais la différence des deux totaux et garde le signe du plus grand en valeur absolue."],
      solution: d === 1 ? `${p(a)} + ${p(b)} = ${res}.` : `${p(a)} − ${p(b)} + ${p(c)} = ${p(a)} + ${p(-b)} + ${p(c)} = ${res}.`,
    };
  },
  decimal: (d) => {
    const a = rnd(11, 99) / (d === 1 ? 10 : 100), b = rnd(2, d === 1 ? 9 : 25);
    const res = Math.round(a * b * 1000) / 1000;
    return {
      statement: `Calcule sans calculatrice : ${fr(a)} × ${b}.`,
      skill: "Calculer avec des nombres décimaux",
      answer_type: "number", choices: null, expected_answer: String(res), accepted_answers: [], points: 1,
      hints: ["Tu peux d'abord calculer le produit sans la virgule.", `Calcule ${Math.round(a * (d === 1 ? 10 : 100))} × ${b}.`, `Replace ensuite la virgule : il y a ${d === 1 ? 1 : 2} chiffre(s) après la virgule dans ${fr(a)}.`],
      solution: `${Math.round(a * (d === 1 ? 10 : 100))} × ${b} = ${Math.round(a * (d === 1 ? 10 : 100)) * b}, donc ${fr(a)} × ${b} = ${fr(res)}.`,
    };
  },
};

const MATH_KEYWORDS: [RegExp, string][] = [
  [/quation|inéquation|littéral/i, "equation"],
  [/fraction/i, "fraction"],
  [/pourcent|évolution/i, "pourcentage"],
  [/pythagore|triangle|trigonom/i, "pythagore"],
  [/proportion|vitesse/i, "proportionnalite"],
  [/probab|binomiale|statisti/i, "probabilite"],
  [/fonction|dérivation|affine|limite|continuité|logarithme/i, "fonction"],
  [/puissance/i, "puissance"],
  [/second degré|discriminant/i, "discriminant"],
  [/relatif/i, "relatifs"],
  [/décima|nombre|calcul/i, "decimal"],
];

type BankItem = Omit<GeneratedExercise, "difficulty" | "points"> & { points?: number };

const BANK: Record<string, BankItem[]> = {
  francais: [
    { statement: "Quelle est la classe grammaticale du mot souligné : « Elle marche **rapidement** » ?", skill: "Identifier la classe d'un mot", answer_type: "choice", choices: ["Adjectif", "Adverbe", "Nom", "Verbe"], expected_answer: "Adverbe", accepted_answers: [], hints: ["Le mot modifie-t-il un nom ou un verbe ?", "Il précise la manière de marcher.", "Les mots invariables en -ment qui modifient un verbe sont souvent des…"], solution: "« Rapidement » est un adverbe de manière : il est invariable et modifie le verbe « marche »." },
    { statement: "Conjugue le verbe « finir » à la 1re personne du pluriel du présent de l'indicatif.", skill: "Conjuguer au présent", answer_type: "text", choices: null, expected_answer: "nous finissons", accepted_answers: ["finissons"], hints: ["« Finir » est un verbe du 2e groupe.", "Les verbes du 2e groupe intercalent « -iss- » au pluriel.", "nous fin-iss-…"], solution: "Nous finissons (2e groupe : radical fin- + -iss- + -ons)." },
    { statement: "Dans « Les enfants que j'ai vus jouaient », pourquoi « vus » s'accorde-t-il au masculin pluriel ?", skill: "Accorder le participe passé avec avoir", answer_type: "open", choices: null, expected_answer: "Le participe passé employé avec avoir s'accorde avec le COD placé avant le verbe : « que », mis pour « les enfants », masculin pluriel.", accepted_answers: [], hints: ["Avec quel auxiliaire le verbe est-il conjugué ?", "Avec « avoir », on cherche le COD et sa position.", "« que » remplace quel groupe nominal ?"], solution: "Avec l'auxiliaire avoir, le participe passé s'accorde avec le COD s'il est placé AVANT le verbe. Ici le COD est « que », pronom relatif qui reprend « les enfants » (masculin pluriel) : on écrit donc « vus »." },
    { statement: "Quel est le temps du verbe dans : « Demain, nous partirons tôt » ?", skill: "Reconnaître les temps de l'indicatif", answer_type: "choice", choices: ["Futur simple", "Conditionnel présent", "Passé simple", "Imparfait"], expected_answer: "Futur simple", accepted_answers: [], hints: ["Le mot « demain » situe l'action.", "La terminaison est -rons.", "Le conditionnel se terminerait par -rions."], solution: "« partirons » est au futur simple (terminaison -rons ; le conditionnel serait « partirions »)." },
  ],
  anglais: [
    { statement: "Complete with the present perfect: « I ___ (never / see) this film. »", skill: "Present perfect", answer_type: "text", choices: null, expected_answer: "have never seen", accepted_answers: ["'ve never seen"], hints: ["Present perfect = have/has + participe passé.", "Le participe passé de « see » est irrégulier.", "see – saw – seen."], solution: "I have never seen this film. (have + never + seen)" },
    { statement: "Choose the correct form: « She ___ to school every day. »", skill: "Present simple", answer_type: "choice", choices: ["go", "goes", "is going", "went"], expected_answer: "goes", accepted_answers: [], hints: ["« every day » indique une habitude.", "Habitude ⇒ présent simple.", "À la 3e personne du singulier, on ajoute -s / -es."], solution: "She goes to school every day : présent simple (habitude), 3e personne du singulier ⇒ goes." },
    { statement: "Translate into English: « Il pleuvait hier. »", skill: "Prétérit continu", answer_type: "text", choices: null, expected_answer: "It was raining yesterday", accepted_answers: ["it rained yesterday", "yesterday it was raining"], hints: ["Quel sujet utilise-t-on pour la météo en anglais ?", "L'imparfait décrivant une action en cours ⇒ was/were + -ing.", "It + was + rain-ing…"], solution: "It was raining yesterday (prétérit en be + -ing pour une action en cours dans le passé ; « It rained yesterday » est aussi accepté)." },
  ],
  espagnol: [
    { statement: "Choisis entre ser et estar : « Mi hermano ___ cansado hoy. »", skill: "Ser / estar", answer_type: "choice", choices: ["es", "está"], expected_answer: "está", accepted_answers: [], hints: ["La fatigue est-elle permanente ou passagère ?", "« hoy » indique un état temporaire.", "État passager ⇒ estar."], solution: "Mi hermano está cansado hoy : état passager ⇒ estar." },
  ],
  histoire: [
    { statement: "En quelle année a eu lieu la prise de la Bastille ?", skill: "Connaître les repères chronologiques", answer_type: "number", choices: null, expected_answer: "1789", accepted_answers: [], hints: ["C'est le début de la Révolution française.", "C'est à la fin du XVIIIe siècle.", "Le 14 juillet de quelle année ?"], solution: "La prise de la Bastille a eu lieu le 14 juillet 1789." },
    { statement: "En quelle année s'est terminée la Seconde Guerre mondiale en Europe ?", skill: "Connaître les repères chronologiques", answer_type: "number", choices: null, expected_answer: "1945", accepted_answers: [], hints: ["Elle a commencé en 1939.", "Elle a duré environ six ans.", "Capitulation allemande le 8 mai…"], solution: "La guerre se termine en Europe le 8 mai 1945 avec la capitulation de l'Allemagne." },
  ],
  "histoire-geographie": [
    { statement: "Quelles sont les trois étapes de l'analyse d'un document historique ?", skill: "Méthode de l'analyse de document", answer_type: "open", choices: null, expected_answer: "Présenter le document (nature, auteur, date, contexte), analyser son contenu (idées principales), puis porter un regard critique (intérêt et limites).", accepted_answers: [], hints: ["Avant d'analyser, il faut identifier le document.", "Pense à : qui ? quand ? quoi ?", "La dernière étape juge la portée et les limites du document."], solution: "1) Présenter : nature, auteur, date, destinataire, contexte. 2) Analyser : dégager et expliquer les idées principales. 3) Critiquer : intérêt et limites du document." },
  ],
  svt: [
    { statement: "Quelle est l'unité de base de tous les êtres vivants ?", skill: "Connaître l'organisation du vivant", answer_type: "text", choices: null, expected_answer: "la cellule", accepted_answers: ["cellule", "une cellule"], hints: ["On l'observe au microscope.", "Elle possède une membrane, un cytoplasme et souvent un noyau.", "Son nom commence par « Cel »."], solution: "La cellule est l'unité de base du vivant : tout être vivant est constitué d'une ou de plusieurs cellules." },
    { statement: "Quel organite contient l'information génétique dans une cellule animale ?", skill: "Connaître la structure de la cellule", answer_type: "choice", choices: ["Le noyau", "La membrane", "Le cytoplasme", "La paroi"], expected_answer: "Le noyau", accepted_answers: [], hints: ["L'ADN y est rangé sous forme de chromosomes.", "C'est souvent la structure la plus visible au centre.", "Son nom commence par N."], solution: "Le noyau contient l'ADN, support de l'information génétique." },
  ],
  "physique-chimie": [
    { statement: "Une voiture parcourt 150 km en 2 heures. Quelle est sa vitesse moyenne en km/h ?", skill: "Calculer une vitesse moyenne", answer_type: "number", choices: null, expected_answer: "75", accepted_answers: [], hints: ["v = d ÷ t.", "d = 150 km et t = 2 h.", "150 ÷ 2 = ?"], solution: "v = d / t = 150 / 2 = 75 km/h." },
    { statement: "Quelle est la formule de la loi d'Ohm reliant tension U, intensité I et résistance R ?", skill: "Connaître la loi d'Ohm", answer_type: "text", choices: null, expected_answer: "U = R × I", accepted_answers: ["u=ri", "u = r x i", "u=r*i", "u = r*i", "u=r×i"], hints: ["La tension s'exprime en volts.", "Elle est proportionnelle à l'intensité.", "U = R multiplié par…"], solution: "Loi d'Ohm : U = R × I (U en volts, R en ohms, I en ampères)." },
  ],
  philosophie: [
    { statement: "Sujet : « La liberté consiste-t-elle à faire ce que l'on veut ? »\nRédige une problématique (une ou deux phrases).", skill: "Formuler une problématique", answer_type: "open", choices: null, expected_answer: "Une problématique qui met en tension l'idée de liberté comme absence de contrainte et celle de liberté comme autonomie (se donner sa propre loi), en interrogeant si suivre ses désirs nous rend vraiment libres.", accepted_answers: [], hints: ["Repère la définition « naïve » de la liberté dans le sujet.", "Faire ce que l'on veut… mais nos désirs viennent-ils vraiment de nous ?", "Oppose deux conceptions de la liberté sous forme de question."], solution: "Exemple : « Si être libre semble d'abord signifier n'être soumis à aucune contrainte, suivre tous ses désirs ne revient-il pas à être esclave de ses passions ? La liberté ne suppose-t-elle pas plutôt la capacité de se donner à soi-même des règles ? »" },
  ],
  ses: [
    { statement: "Le PIB d'un pays passe de 200 à 210 milliards d'euros. Quel est son taux de croissance (en %) ?", skill: "Calculer un taux de variation", answer_type: "number", choices: null, expected_answer: "5", accepted_answers: [], hints: ["Taux de variation = (valeur d'arrivée − valeur de départ) / valeur de départ × 100.", "(210 − 200) / 200.", "10 / 200 × 100 = ?"], solution: "Taux = (210 − 200) / 200 × 100 = 5 %." },
    { statement: "Comment appelle-t-on le processus par lequel un individu intériorise les normes et les valeurs de la société ?", skill: "Maîtriser le vocabulaire sociologique", answer_type: "text", choices: null, expected_answer: "la socialisation", accepted_answers: ["socialisation"], hints: ["Il commence dès l'enfance, dans la famille.", "On distingue sa forme primaire et secondaire.", "Son nom commence par « Social »."], solution: "C'est la socialisation (primaire dans l'enfance, secondaire à l'âge adulte)." },
  ],
};

function topicGenerator(topicTitle: string): Gen | null {
  for (const [re, key] of MATH_KEYWORDS) if (re.test(topicTitle)) return MATH[key];
  return null;
}

export function demoExercises(opts: { subjectSlug: string; subjectName: string; topicTitle: string; difficulty: 1 | 2 | 3; count: number }): GeneratedExercise[] {
  const isMath = /math/.test(opts.subjectSlug);
  const out: GeneratedExercise[] = [];
  const gen = isMath ? topicGenerator(opts.topicTitle) : null;
  const bank = BANK[opts.subjectSlug] ?? [];
  const mathPool = Object.values(MATH);
  for (let i = 0; i < opts.count; i++) {
    if (isMath) {
      const g = gen ?? mathPool[i % mathPool.length];
      out.push({ ...g(opts.difficulty), difficulty: opts.difficulty });
    } else if (bank.length && i < bank.length) {
      const item = bank[(i + rnd(0, bank.length - 1)) % bank.length];
      if (out.some((e) => e.statement === item.statement)) {
        out.push(openQuestion(opts.subjectName, opts.topicTitle, opts.difficulty, i));
      } else out.push({ ...item, points: item.points ?? 2, difficulty: opts.difficulty });
    } else {
      out.push(openQuestion(opts.subjectName, opts.topicTitle, opts.difficulty, i));
    }
  }
  return out;
}

const OPEN_PROMPTS = [
  (t: string) => `Explique avec tes propres mots la notion principale du chapitre « ${t} », puis donne un exemple précis.`,
  (t: string) => `Cite deux idées clés du chapitre « ${t} » et explique en quoi elles sont liées.`,
  (t: string) => `Quelle erreur fréquente les élèves commettent-ils sur « ${t} » ? Explique comment l'éviter.`,
];

function openQuestion(subject: string, topic: string, d: 1 | 2 | 3, i: number): GeneratedExercise {
  return {
    statement: OPEN_PROMPTS[i % OPEN_PROMPTS.length](topic),
    skill: `Restituer et expliquer les notions de ${subject}`,
    answer_type: "open", choices: null,
    expected_answer: `Une réponse rédigée, structurée, qui définit les notions de « ${topic} », s'appuie sur un exemple et utilise le vocabulaire du cours.`,
    accepted_answers: [], points: 3, difficulty: d,
    hints: ["Commence par définir le mot-clé du chapitre en une phrase.", "Ajoute un exemple vu en cours ou tiré de la vie quotidienne.", "Termine par une phrase qui relie l'exemple à la définition."],
    solution: `Une bonne réponse : 1) une définition précise de la notion ; 2) un exemple concret et correctement expliqué ; 3) le vocabulaire du cours sur « ${topic} ». (Mode démonstration : correction indicative.)`,
  };
}

export function demoGradeOpen(answer: string, expected: string): GradeResult {
  const words = new Set(normalizeText(expected).split(" ").filter((w) => w.length > 4));
  const got = normalizeText(answer).split(" ");
  const overlap = got.filter((w) => words.has(w)).length;
  const lengthOk = answer.trim().length >= 60;
  const ratio = Math.min(1, (lengthOk ? 0.4 : 0.15) + Math.min(0.6, overlap * 0.1));
  return {
    is_correct: ratio >= 0.6,
    score_ratio: Math.round(ratio * 100) / 100,
    summary: `Correction indicative (mode démonstration, sans IA) : ta réponse ${lengthOk ? "est développée" : "est trop courte"} et reprend ${overlap} notion(s) attendue(s). Compare-la avec la correction détaillée.`,
    errors: lengthOk ? [] : ["Réponse trop brève : développe ton explication."],
    advice: "Structure ta réponse : définition, exemple, conclusion.",
  };
}

export function demoTutorReply(message: string, ctx: { level: string; integrity: boolean }): string {
  const m = message.toLowerCase();
  const homework = ctx.integrity || /à rendre|a rendre|devoir maison|dm |contrôle|controle|interro|note/.test(m);
  const subject = /fraction|fonction|équation|equation|probab|pythagore|maths?/.test(m) ? "mathématiques" : /dissert|introduction|commentaire/.test(m) ? "méthodologie" : "ton cours";
  const intro = homework
    ? "Je vois qu'il s'agit d'un travail noté ou à rendre : je ne vais pas te donner la réponse toute faite, mais je vais t'aider à la construire toi-même. 💪"
    : `D'accord ! On va travailler ça ensemble, étape par étape, à un niveau adapté à la classe de ${ctx.level}.`;
  return [
    intro,
    "",
    "**1. L'idée simple**",
    `Commence par me dire avec tes mots ce que tu as compris de cette notion en ${subject}, même si c'est flou. On part toujours de ce que tu sais déjà.`,
    "",
    "**2. Un exemple**",
    "Prends un exemple très simple (des petits nombres, une phrase courte) et essaie d'appliquer la règle de ton cours dessus.",
    "",
    "**3. À toi de jouer**",
    "Envoie-moi ta tentative : je te donnerai un indice si tu bloques, puis je corrigerai en t'expliquant tes erreurs.",
    "",
    "_Mode démonstration : cette réponse est un modèle générique. Configure une clé IA (voir README) pour activer le vrai professeur intelligent._",
  ].join("\n");
}

export function demoAnalysis(results: { skill: string; ratio: number }[], score20: number): AnalysisResult {
  const bySkill = new Map<string, number[]>();
  results.forEach((r) => bySkill.set(r.skill, [...(bySkill.get(r.skill) ?? []), r.ratio]));
  const avg = [...bySkill.entries()].map(([s, v]) => ({ s, a: v.reduce((x, y) => x + y, 0) / v.length }));
  return {
    summary: `Tu obtiens ${String(score20).replace(".", ",")}/20 à cette évaluation d'entraînement. ${score20 >= 14 ? "C'est un très bon résultat : continue sur cette lancée." : score20 >= 10 ? "Les bases sont là ; quelques points restent à consolider." : "Ce chapitre mérite d'être retravaillé : reprends le cours puis refais des exercices ciblés."}`,
    strengths: avg.filter((x) => x.a >= 0.7).map((x) => x.s),
    weaknesses: avg.filter((x) => x.a < 0.7).map((x) => x.s),
    advice: [
      "Relis la correction de chaque question ratée et refais-la sans regarder.",
      "Programme une séance d'exercices ciblés sur les compétences à renforcer.",
      "Refais une évaluation dans quelques jours pour mesurer ta progression.",
    ],
  };
}

export function demoRevisionSheet(subject: string, topic: string): RevisionSheetResult {
  return {
    title: `Fiche — ${topic}`,
    summary: `Cette fiche structure tes révisions sur « ${topic} » (${subject}). Mode démonstration : le contenu est un gabarit méthodologique ; avec une clé IA configurée, la fiche est rédigée spécifiquement pour ce chapitre.`,
    key_points: ["Définitions essentielles du chapitre à connaître par cœur.", "Méthode type à appliquer dans les exercices.", "Liens avec les chapitres précédents."],
    definitions: [{ term: topic, definition: "À compléter avec la définition de ton cours." }],
    worked_example: "Reprends un exercice corrigé en classe et réécris chaque étape en justifiant.",
    pitfalls: ["Apprendre sans s'entraîner : fais toujours au moins un exercice après avoir relu.", "Négliger la rédaction : justifie chaque étape."],
    quick_quiz: [{ question: `Quelle est la notion centrale de « ${topic} » ?`, answer: "Vérifie ta réponse dans ton cours." }],
  };
}
