/**
 * Catalogue initial de STUDYIA.
 *
 * IMPORTANT : ces chapitres sont une base de travail rédigée par l'équipe produit.
 * Ils ne constituent PAS une intégration des programmes officiels de l'Éducation nationale
 * ou des maquettes universitaires. Tous les contenus sont marqués « unverified » et doivent
 * être vérifiés par un administrateur (espace /admin/catalogue) avant d'être présentés comme tels.
 */
import type { Cycle, SchoolLevel } from "@/lib/types";
import { stableId } from "./stable-id";

export const SEED_LEVELS: SchoolLevel[] = [
  { id: "6e", cycle: "college", label: "6e", sort_order: 1, is_active: true },
  { id: "5e", cycle: "college", label: "5e", sort_order: 2, is_active: true },
  { id: "4e", cycle: "college", label: "4e", sort_order: 3, is_active: true },
  { id: "3e", cycle: "college", label: "3e", sort_order: 4, is_active: true },
  { id: "seconde", cycle: "lycee", label: "Seconde", sort_order: 5, is_active: true },
  { id: "premiere", cycle: "lycee", label: "Première", sort_order: 6, is_active: true },
  { id: "terminale", cycle: "lycee", label: "Terminale", sort_order: 7, is_active: true },
  { id: "l1", cycle: "universite", label: "Licence 1", sort_order: 8, is_active: true },
  { id: "l2", cycle: "universite", label: "Licence 2", sort_order: 9, is_active: true },
  { id: "l3", cycle: "universite", label: "Licence 3", sort_order: 10, is_active: true },
  { id: "m1", cycle: "universite", label: "Master 1", sort_order: 11, is_active: true },
  { id: "m2", cycle: "universite", label: "Master 2", sort_order: 12, is_active: true },
  { id: "autre-formation", cycle: "universite", label: "Autres formations", sort_order: 13, is_active: true },
];

type SubjectSeed = { slug: string; name: string; category: string; color: string };

const C = {
  sciences: "#6366f1",
  lettres: "#ec4899",
  humanites: "#f59e0b",
  langues: "#10b981",
  arts: "#a855f7",
  eco: "#0ea5e9",
  techno: "#14b8a6",
};

export const SEED_SUBJECTS: Record<Cycle, SubjectSeed[]> = {
  college: [
    { slug: "francais", name: "Français", category: "Lettres", color: C.lettres },
    { slug: "maths", name: "Mathématiques", category: "Sciences", color: C.sciences },
    { slug: "histoire", name: "Histoire", category: "Humanités", color: C.humanites },
    { slug: "geographie", name: "Géographie", category: "Humanités", color: C.humanites },
    { slug: "emc", name: "EMC", category: "Humanités", color: C.humanites },
    { slug: "anglais", name: "Anglais", category: "Langues", color: C.langues },
    { slug: "espagnol", name: "Espagnol", category: "Langues", color: C.langues },
    { slug: "allemand", name: "Allemand", category: "Langues", color: C.langues },
    { slug: "svt", name: "SVT", category: "Sciences", color: C.sciences },
    { slug: "physique-chimie", name: "Physique-chimie", category: "Sciences", color: C.sciences },
    { slug: "technologie", name: "Technologie", category: "Technologie", color: C.techno },
    { slug: "arts-plastiques", name: "Arts plastiques", category: "Arts", color: C.arts },
    { slug: "education-musicale", name: "Éducation musicale", category: "Arts", color: C.arts },
  ],
  lycee: [
    { slug: "maths", name: "Mathématiques", category: "Sciences", color: C.sciences },
    { slug: "francais", name: "Français", category: "Lettres", color: C.lettres },
    { slug: "philosophie", name: "Philosophie", category: "Lettres", color: C.lettres },
    { slug: "histoire-geographie", name: "Histoire-géographie", category: "Humanités", color: C.humanites },
    { slug: "ses", name: "SES", category: "Économie", color: C.eco },
    { slug: "physique-chimie", name: "Physique-chimie", category: "Sciences", color: C.sciences },
    { slug: "svt", name: "SVT", category: "Sciences", color: C.sciences },
    { slug: "snt", name: "Sciences numériques et technologie", category: "Technologie", color: C.techno },
    { slug: "nsi", name: "NSI", category: "Technologie", color: C.techno },
    { slug: "hggsp", name: "HGGSP", category: "Humanités", color: C.humanites },
    { slug: "hlp", name: "HLP", category: "Lettres", color: C.lettres },
    { slug: "llcer", name: "LLCER", category: "Langues", color: C.langues },
    { slug: "si", name: "Sciences de l'ingénieur", category: "Technologie", color: C.techno },
    { slug: "management", name: "Management", category: "Économie", color: C.eco },
    { slug: "economie", name: "Économie", category: "Économie", color: C.eco },
    { slug: "droit", name: "Droit", category: "Économie", color: C.eco },
    { slug: "comptabilite", name: "Comptabilité", category: "Économie", color: C.eco },
    { slug: "langues-vivantes", name: "Langues vivantes", category: "Langues", color: C.langues },
  ],
  universite: [
    { slug: "economie", name: "Économie", category: "Économie & gestion", color: C.eco },
    { slug: "gestion", name: "Gestion", category: "Économie & gestion", color: C.eco },
    { slug: "droit", name: "Droit", category: "Droit", color: C.humanites },
    { slug: "informatique", name: "Informatique", category: "Sciences", color: C.techno },
    { slug: "mathematiques", name: "Mathématiques", category: "Sciences", color: C.sciences },
    { slug: "sciences", name: "Sciences", category: "Sciences", color: C.sciences },
    { slug: "lettres", name: "Lettres", category: "Lettres & SHS", color: C.lettres },
    { slug: "histoire", name: "Histoire", category: "Lettres & SHS", color: C.humanites },
    { slug: "psychologie", name: "Psychologie", category: "Lettres & SHS", color: C.lettres },
    { slug: "sociologie", name: "Sociologie", category: "Lettres & SHS", color: C.lettres },
    { slug: "langues", name: "Langues", category: "Langues", color: C.langues },
    { slug: "commerce", name: "Commerce", category: "Économie & gestion", color: C.eco },
    { slug: "finance", name: "Finance", category: "Économie & gestion", color: C.eco },
    { slug: "ingenierie", name: "Ingénierie", category: "Sciences", color: C.techno },
  ],
};

/** Chapitres de départ : [cycle, slug matière, niveau (null = tout le cycle), titres] */
type TopicSeed = [Cycle, string, string | null, string[]];

const TOPICS: TopicSeed[] = [
  ["college", "maths", "6e", ["Nombres décimaux", "Fractions", "Proportionnalité", "Périmètres et aires", "Angles"]],
  ["college", "maths", "5e", ["Nombres relatifs", "Opérations sur les fractions", "Introduction au calcul littéral", "Pourcentages", "Triangles"]],
  ["college", "maths", "4e", ["Puissances", "Calcul littéral", "Équations du premier degré", "Théorème de Pythagore", "Proportionnalité et vitesses"]],
  ["college", "maths", "3e", ["Fonctions linéaires et affines", "Équations et inéquations", "Théorème de Thalès", "Trigonométrie", "Probabilités", "Statistiques"]],
  ["college", "francais", null, ["Classes grammaticales", "Fonctions dans la phrase", "Conjugaison des temps de l'indicatif", "Accords et orthographe", "Compréhension de texte", "Rédaction et argumentation"]],
  ["college", "anglais", null, ["Present simple et present continuous", "Prétérit", "Present perfect", "Vocabulaire du quotidien", "Compréhension écrite"]],
  ["college", "espagnol", null, ["Présent de l'indicatif", "Ser et estar", "Vocabulaire du quotidien"]],
  ["college", "allemand", null, ["Conjugaison au présent", "Les cas (nominatif, accusatif)", "Vocabulaire du quotidien"]],
  ["college", "histoire", null, ["Repères chronologiques", "La Révolution française", "Les guerres mondiales", "Analyse de document historique"]],
  ["college", "geographie", null, ["Lire une carte", "Les espaces urbains", "La mondialisation"]],
  ["college", "emc", null, ["Les valeurs de la République", "Les institutions", "Laïcité et citoyenneté"]],
  ["college", "svt", null, ["La cellule", "La nutrition", "La reproduction", "La Terre et son évolution"]],
  ["college", "physique-chimie", null, ["États et transformations de la matière", "Électricité", "Mouvements et vitesses", "Énergie"]],
  ["college", "technologie", null, ["Analyse d'un objet technique", "Programmation par blocs", "Chaîne d'énergie et d'information"]],
  ["college", "arts-plastiques", null, ["Analyse d'une œuvre", "Vocabulaire plastique"]],
  ["college", "education-musicale", null, ["Écoute et analyse d'œuvres", "Vocabulaire musical"]],
  ["lycee", "maths", "seconde", ["Nombres et calculs", "Fonctions de référence", "Vecteurs", "Statistiques", "Probabilités"]],
  ["lycee", "maths", "premiere", ["Second degré", "Dérivation", "Suites numériques", "Produit scalaire", "Probabilités conditionnelles"]],
  ["lycee", "maths", "terminale", ["Limites de fonctions", "Continuité", "Fonction logarithme", "Intégration", "Loi binomiale"]],
  ["lycee", "francais", null, ["Méthode de la dissertation", "Méthode du commentaire de texte", "Grammaire pour l'examen", "La poésie", "Le roman", "Le théâtre", "La littérature d'idées"]],
  ["lycee", "philosophie", "terminale", ["Introduction de dissertation", "Explication de texte", "La conscience", "La liberté", "Le devoir", "L'État", "La vérité"]],
  ["lycee", "ses", null, ["Le marché", "La croissance économique", "Le chômage", "La socialisation", "La mobilité sociale"]],
  ["lycee", "histoire-geographie", null, ["Analyse de document", "Composition", "Croquis et schéma"]],
  ["lycee", "physique-chimie", null, ["Mouvement et forces", "Ondes", "Réactions chimiques", "Énergie"]],
  ["lycee", "svt", null, ["Génétique", "Écosystèmes", "Corps humain et santé", "Géologie"]],
  ["lycee", "snt", "seconde", ["Internet", "Données structurées", "Photographie numérique"]],
  ["lycee", "nsi", null, ["Types de base", "Algorithmique", "Programmation Python", "Bases de données", "Réseaux"]],
  ["lycee", "hggsp", null, ["Puissance", "Frontières", "Patrimoine"]],
  ["lycee", "hlp", null, ["Les pouvoirs de la parole", "Les représentations du monde"]],
  ["lycee", "llcer", null, ["Compréhension et analyse de textes", "Expression écrite"]],
  ["lycee", "si", null, ["Modélisation des systèmes", "Chaîne de puissance"]],
  ["lycee", "management", null, ["Les organisations", "Prise de décision"]],
  ["lycee", "economie", null, ["Les agents économiques", "Le financement de l'économie"]],
  ["lycee", "droit", null, ["Les sources du droit", "Le contrat"]],
  ["lycee", "comptabilite", null, ["Le bilan", "Le compte de résultat"]],
  ["lycee", "langues-vivantes", null, ["Compréhension orale", "Expression écrite", "Grammaire essentielle"]],
  ["universite", "economie", null, ["Microéconomie", "Macroéconomie", "Statistiques appliquées"]],
  ["universite", "gestion", null, ["Comptabilité générale", "Contrôle de gestion"]],
  ["universite", "droit", null, ["Droit constitutionnel", "Droit civil", "Méthodologie du cas pratique"]],
  ["universite", "informatique", null, ["Algorithmique", "Programmation", "Bases de données", "Systèmes"]],
  ["universite", "mathematiques", null, ["Analyse", "Algèbre linéaire", "Probabilités"]],
  ["universite", "sciences", null, ["Méthodologie scientifique", "Physique générale", "Chimie générale"]],
  ["universite", "lettres", null, ["Analyse littéraire", "Histoire littéraire"]],
  ["universite", "histoire", null, ["Méthodologie de la dissertation historique", "Commentaire de document"]],
  ["universite", "psychologie", null, ["Psychologie cognitive", "Psychologie du développement", "Statistiques en psychologie"]],
  ["universite", "sociologie", null, ["Auteurs fondateurs", "Méthodes d'enquête"]],
  ["universite", "langues", null, ["Grammaire avancée", "Traduction"]],
  ["universite", "commerce", null, ["Marketing", "Négociation commerciale"]],
  ["universite", "finance", null, ["Mathématiques financières", "Analyse financière"]],
  ["universite", "ingenierie", null, ["Mécanique", "Électronique", "Gestion de projet"]],
];

/** Sous-chapitres / leçons / compétences de départ pour quelques chapitres. */
const UNITS: Record<string, [kind: "subchapter" | "lesson" | "skill", title: string][]> = {
  "college/maths/Équations du premier degré": [
    ["lesson", "Qu'est-ce qu'une équation ?"],
    ["skill", "Résoudre ax + b = c"],
    ["skill", "Mettre un problème en équation"],
  ],
  "college/maths/Théorème de Pythagore": [
    ["lesson", "Énoncé et réciproque"],
    ["skill", "Calculer la longueur d'un côté"],
    ["skill", "Démontrer qu'un triangle est rectangle"],
  ],
  "college/maths/Fonctions linéaires et affines": [
    ["subchapter", "Notion de fonction"],
    ["lesson", "Image et antécédent"],
    ["skill", "Lire graphiquement une image"],
    ["skill", "Déterminer une fonction affine"],
  ],
  "college/maths/Probabilités": [
    ["lesson", "Vocabulaire des probabilités"],
    ["skill", "Calculer une probabilité simple"],
  ],
  "lycee/maths/Second degré": [
    ["lesson", "Forme canonique"],
    ["skill", "Calculer le discriminant"],
    ["skill", "Résoudre une équation du second degré"],
  ],
  "lycee/philosophie/Introduction de dissertation": [
    ["lesson", "Les étapes d'une introduction"],
    ["skill", "Analyser les termes du sujet"],
    ["skill", "Formuler une problématique"],
  ],
  "lycee/francais/Méthode de la dissertation": [
    ["lesson", "Analyser le sujet"],
    ["skill", "Construire un plan"],
    ["skill", "Rédiger une introduction"],
  ],
};

export function subjectId(cycle: Cycle, slug: string) {
  return stableId(`subject:${cycle}:${slug}`);
}

export function buildSeedCatalog() {
  const now = "2026-12-01T00:00:00.000Z";
  const subjects = (Object.keys(SEED_SUBJECTS) as Cycle[]).flatMap((cycle) =>
    SEED_SUBJECTS[cycle].map((s, i) => ({
      id: subjectId(cycle, s.slug),
      slug: s.slug,
      cycle,
      name: s.name,
      category: s.category,
      color: s.color,
      sort_order: i + 1,
      is_active: true,
    })),
  );
  const topics: {
    id: string; subject_id: string; level_id: string | null; parent_id: null; title: string;
    description: null; sort_order: number; verification_status: "unverified"; verified_at: null;
    source: string; created_at: string;
  }[] = [];
  const units: {
    id: string; topic_id: string; kind: "subchapter" | "lesson" | "skill"; title: string; content: null;
    sort_order: number; verification_status: "unverified"; created_at: string;
  }[] = [];
  for (const [cycle, slug, level, titles] of TOPICS) {
    titles.forEach((title, i) => {
      const id = stableId(`topic:${cycle}:${slug}:${level ?? "*"}:${title}`);
      topics.push({
        id, subject_id: subjectId(cycle, slug), level_id: level, parent_id: null, title,
        description: null, sort_order: i + 1, verification_status: "unverified", verified_at: null,
        source: "Base STUDYIA initiale (à vérifier)", created_at: now,
      });
      (UNITS[`${cycle}/${slug}/${title}`] || []).forEach(([kind, utitle], j) => {
        units.push({
          id: stableId(`unit:${id}:${utitle}`), topic_id: id, kind, title: utitle, content: null,
          sort_order: j + 1, verification_status: "unverified", created_at: now,
        });
      });
    });
  }
  return { levels: SEED_LEVELS, subjects, topics, units };
}
