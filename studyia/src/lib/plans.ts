import type { PlanFeatures, PlanId, SubscriptionPlan, UsageKind } from "./types";

/** Coût en « crédits IA » de chaque action. Une action = un appel au modèle. */
export const USAGE_COST: Record<UsageKind, number> = {
  tutor: 1,
  exercise_generation: 1,
  open_correction: 1,
  assessment_generation: 2,
  assessment_analysis: 1,
  revision_sheet: 2,
  plan_objectives: 2,
};

export const USAGE_LABEL: Record<UsageKind, string> = {
  tutor: "Question au professeur IA",
  exercise_generation: "Génération d'exercices",
  open_correction: "Correction rédigée par l'IA",
  assessment_generation: "Génération d'évaluation",
  assessment_analysis: "Analyse d'évaluation",
  revision_sheet: "Fiche de révision",
  plan_objectives: "Objectifs de séances détaillés",
};

export const QUOTA_WARNING_RATIO = 0.8;

const base: PlanFeatures = {
  tutor: true,
  exercises: true,
  study_plan: true,
  dashboard: true,
  custom_assessments: false,
  deep_correction: false,
  revision_sheets: false,
  adaptive_plan: false,
  detailed_analysis: false,
  advanced_tracking: false,
  ai_session_objectives: false,
  max_exercises_per_request: 3,
  max_assessment_questions: 10,
};

export const DEFAULT_PLANS: Omit<SubscriptionPlan, "updated_at" | "highlights">[] = [
  {
    id: "free", name: "Découverte", tagline: "Pour essayer STUDYIA sans engagement",
    price_cents: 0, currency: "eur", monthly_ai_quota: 20,
    features: { ...base }, stripe_price_id: null, is_active: true, sort_order: 0,
  },
  {
    id: "standard", name: "Standard", tagline: "L'essentiel pour travailler chaque jour",
    price_cents: 100, currency: "eur", monthly_ai_quota: 150,
    features: { ...base, max_exercises_per_request: 5 }, stripe_price_id: null, is_active: true, sort_order: 1,
  },
  {
    id: "expert", name: "Expert", tagline: "Un accompagnement adaptatif et approfondi",
    price_cents: 500, currency: "eur", monthly_ai_quota: 600,
    features: {
      ...base, custom_assessments: true, deep_correction: true, revision_sheets: true,
      adaptive_plan: true, detailed_analysis: true, max_exercises_per_request: 10, max_assessment_questions: 20,
    },
    stripe_price_id: null, is_active: true, sort_order: 2,
  },
  {
    id: "maximum", name: "Maximum", tagline: "Le suivi le plus complet et le plus personnalisé",
    price_cents: 1000, currency: "eur", monthly_ai_quota: 1500,
    features: {
      ...base, custom_assessments: true, deep_correction: true, revision_sheets: true,
      adaptive_plan: true, detailed_analysis: true, advanced_tracking: true, ai_session_objectives: true,
      max_exercises_per_request: 15, max_assessment_questions: 30,
    },
    stripe_price_id: null, is_active: true, sort_order: 3,
  },
];

export const PLAN_ORDER: PlanId[] = ["free", "standard", "expert", "maximum"];

/**
 * Les arguments commerciaux sont DÉRIVÉS des fonctionnalités réellement activées :
 * impossible d'afficher une fonctionnalité payante qui n'existe pas dans le code.
 */
export function planHighlights(p: Pick<SubscriptionPlan, "monthly_ai_quota" | "features">): string[] {
  const f = p.features;
  const out = [`${p.monthly_ai_quota} crédits IA par mois`];
  if (f.tutor) out.push("Professeur IA personnalisé");
  if (f.exercises) out.push(`Exercices personnalisés (jusqu'à ${f.max_exercises_per_request} par génération)`);
  out.push(f.deep_correction ? "Corrections approfondies par l'IA" : "Corrections automatiques classiques");
  if (f.study_plan) out.push("Programme de travail personnalisé");
  if (f.dashboard) out.push("Tableau de bord de progression");
  out.push(
    f.custom_assessments
      ? `Évaluations personnalisées (jusqu'à ${f.max_assessment_questions} questions, durée et difficulté au choix)`
      : `Évaluations d'entraînement au format standard (${f.max_assessment_questions} questions)`,
  );
  if (f.revision_sheets) out.push("Fiches de révision avancées");
  if (f.adaptive_plan) out.push("Programme adaptatif selon tes résultats");
  if (f.detailed_analysis) out.push("Analyses détaillées des évaluations");
  if (f.advanced_tracking) out.push("Suivi avancé : maîtrise par chapitre et historique complet");
  if (f.ai_session_objectives) out.push("Objectifs de séance rédigés par l'IA");
  return out;
}

export const FEATURE_LABELS: Record<keyof PlanFeatures, string> = {
  tutor: "Professeur IA",
  exercises: "Exercices personnalisés",
  study_plan: "Programme de travail",
  dashboard: "Tableau de bord",
  custom_assessments: "Évaluations personnalisées",
  deep_correction: "Corrections approfondies",
  revision_sheets: "Fiches de révision avancées",
  adaptive_plan: "Programme adaptatif",
  detailed_analysis: "Analyses détaillées",
  advanced_tracking: "Suivi avancé de progression",
  ai_session_objectives: "Objectifs de séance par l'IA",
  max_exercises_per_request: "Exercices max par génération",
  max_assessment_questions: "Questions max par évaluation",
};

export function formatPrice(cents: number, currency = "eur") {
  if (cents === 0) return "Gratuit";
  return new Intl.NumberFormat("fr-FR", { style: "currency", currency: currency.toUpperCase() }).format(cents / 100);
}

export const DAILY_MINUTES_OPTIONS = [15, 30, 45, 60, 90, 120] as const;

export function formatMinutes(m: number) {
  if (m < 60) return `${m} min`;
  const h = Math.floor(m / 60);
  const r = m % 60;
  return r ? `${h} h ${r.toString().padStart(2, "0")}` : `${h} h`;
}

export const DAY_NAMES = ["", "Lundi", "Mardi", "Mercredi", "Jeudi", "Vendredi", "Samedi", "Dimanche"];
