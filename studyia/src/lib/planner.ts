/**
 * Algorithme de personnalisation du programme de travail (pur, testé unitairement).
 *
 * Entrées : temps quotidien, jours de travail, matières choisies, difficultés déclarées,
 * maîtrise mesurée (résultats aux exercices/évaluations), écart entre moyenne actuelle et cible.
 * Sortie : séances hebdomadaires en blocs de 15 minutes regroupés par matière.
 */
import type { SessionActivity } from "./types";

export interface PlannerSubject {
  id: string;
  name: string;
  difficultyTopicIds: string[]; // chapitres signalés comme difficiles
  mastery: number | null; // 0..100, null si aucune donnée
}

export interface PlannerInput {
  dailyMinutes: number;
  studyDays: number[]; // 1..7
  subjects: PlannerSubject[];
  currentAverage: number | null;
  targetAverage: number | null;
  includeWeeklyAssessment: boolean;
}

export interface PlannedSession {
  day_of_week: number;
  subject_id: string | null;
  topic_id: string | null;
  minutes: number;
  activity: SessionActivity;
  sort_order: number;
}

export interface PlannerOutput {
  sessions: PlannedSession[];
  weights: Record<string, number>;
  rationale: string[];
  headline: string;
}

const BLOCK = 15;

export function subjectWeight(s: PlannerSubject, gap: number): number {
  let w = 1;
  w += Math.min(s.difficultyTopicIds.length, 4) * 0.5; // difficultés déclarées
  if (s.mastery !== null) w += (100 - Math.max(0, Math.min(100, s.mastery))) / 50; // 0..2 selon la maîtrise
  else w += 0.5; // inconnu : légère priorité pour évaluer le niveau
  if (gap >= 4) w *= 1.1;
  return Math.round(w * 100) / 100;
}

/** Répartition proportionnelle par la méthode des plus forts restes. */
export function allocateBlocks(weights: Record<string, number>, total: number): Record<string, number> {
  const ids = Object.keys(weights);
  const out: Record<string, number> = Object.fromEntries(ids.map((id) => [id, 0]));
  if (!ids.length || total <= 0) return out;
  // au moins un bloc par matière si possible
  let remaining = total;
  if (total >= ids.length) {
    ids.forEach((id) => (out[id] = 1));
    remaining -= ids.length;
  }
  const sum = ids.reduce((s, id) => s + weights[id], 0);
  const raw = ids.map((id) => ({ id, exact: (weights[id] / sum) * remaining }));
  raw.forEach((r) => (out[r.id] += Math.floor(r.exact)));
  let left = total - Object.values(out).reduce((a, b) => a + b, 0);
  raw
    .sort((a, b) => (b.exact % 1) - (a.exact % 1) || weights[b.id] - weights[a.id])
    .forEach((r) => {
      if (left > 0) {
        out[r.id] += 1;
        left -= 1;
      }
    });
  return out;
}

export function buildWeeklyPlan(input: PlannerInput): PlannerOutput {
  const days = [...new Set(input.studyDays)].filter((d) => d >= 1 && d <= 7).sort();
  const studyDays = days.length ? days : [1, 2, 3, 4, 5];
  const daily = Math.max(BLOCK, Math.round(input.dailyMinutes / BLOCK) * BLOCK);
  const blocksPerDay = daily / BLOCK;
  const gap = input.currentAverage !== null && input.targetAverage !== null ? input.targetAverage - input.currentAverage : 0;
  const rationale: string[] = [];

  const sessions: PlannedSession[] = [];
  const dayBlocks: Record<number, number> = Object.fromEntries(studyDays.map((d) => [d, blocksPerDay]));

  // 1. Évaluation d'entraînement hebdomadaire le dernier jour travaillé (au moins 30 min disponibles sur la semaine)
  const lastDay = studyDays[studyDays.length - 1];
  if (input.includeWeeklyAssessment && input.subjects.length && blocksPerDay * studyDays.length >= 4) {
    const assessBlocks = Math.min(blocksPerDay, 2);
    sessions.push({ day_of_week: lastDay, subject_id: null, topic_id: null, minutes: assessBlocks * BLOCK, activity: "assessment", sort_order: 0 });
    dayBlocks[lastDay] -= assessBlocks;
    rationale.push(`Une évaluation d'entraînement de ${assessBlocks * BLOCK} minutes chaque ${dayName(lastDay)} pour mesurer tes progrès.`);
  }

  if (!input.subjects.length) {
    return { sessions, weights: {}, rationale: ["Ajoute au moins une matière pour construire ton programme."], headline: "Programme à compléter" };
  }

  // 2. Pondération des matières
  const weights = Object.fromEntries(input.subjects.map((s) => [s.id, subjectWeight(s, gap)]));
  const totalBlocks = Object.values(dayBlocks).reduce((a, b) => a + b, 0);
  const alloc = allocateBlocks(weights, totalBlocks);

  const ranked = [...input.subjects].sort((a, b) => weights[b.id] - weights[a.id]);
  const top = ranked.filter((s) => s.difficultyTopicIds.length || (s.mastery !== null && s.mastery < 60)).slice(0, 2);
  if (top.length) rationale.push(`Priorité à ${top.map((s) => s.name).join(" et ")} : difficultés signalées ou maîtrise à renforcer.`);
  if (gap > 0) rationale.push(`Objectif : gagner ${fmt(gap)} point${gap >= 2 ? "s" : ""} de moyenne — progression régulière plutôt que révisions de dernière minute.`);
  if (gap >= 5) rationale.push("L'écart visé est important : le programme privilégie les exercices d'application. Un tel objectif demande du temps, sans garantie de résultat.");

  // 3. Placement : on remplit jour par jour en alternant les matières, sans répéter une matière le même jour si possible
  const pool: { id: string; left: number }[] = ranked.map((s) => ({ id: s.id, left: alloc[s.id] }));
  const topicCursor: Record<string, number> = {};
  const activityCursor: Record<string, number> = {};
  const activities: SessionActivity[] = gap >= 3 ? ["exercises", "lesson", "exercises", "review"] : ["lesson", "exercises", "review", "exercises"];

  for (const day of studyDays) {
    const used = new Map<string, number>();
    let blocks = dayBlocks[day];
    while (blocks > 0) {
      const candidates = pool.filter((p) => p.left > 0).sort((a, b) => (used.has(a.id) ? 1 : 0) - (used.has(b.id) ? 1 : 0) || b.left - a.left);
      const pick = candidates[0];
      if (!pick) break;
      // regrouper 2 blocs consécutifs (30 min) d'une même matière quand c'est possible
      const take = Math.min(pick.left, blocks, used.has(pick.id) ? 1 : pick.left >= 2 && blocks >= 2 && blocksPerDay >= 4 ? 2 : 1);
      pick.left -= take;
      blocks -= take;
      used.set(pick.id, (used.get(pick.id) ?? 0) + take);
      const subj = input.subjects.find((s) => s.id === pick.id)!;
      const ti = topicCursor[pick.id] ?? 0;
      const topic = subj.difficultyTopicIds.length ? subj.difficultyTopicIds[ti % subj.difficultyTopicIds.length] : null;
      topicCursor[pick.id] = ti + 1;
      const ai = activityCursor[pick.id] ?? 0;
      activityCursor[pick.id] = ai + 1;
      sessions.push({ day_of_week: day, subject_id: pick.id, topic_id: topic, minutes: take * BLOCK, activity: activities[ai % activities.length], sort_order: 0 });
    }
  }

  // 4. Fusion des séances consécutives identiques et numérotation
  const merged: PlannedSession[] = [];
  for (const day of studyDays) {
    const list = sessions.filter((s) => s.day_of_week === day).sort((a, b) => (a.activity === "assessment" ? 1 : 0) - (b.activity === "assessment" ? 1 : 0));
    const out: PlannedSession[] = [];
    for (const s of list) {
      const prev = out[out.length - 1];
      if (prev && prev.subject_id === s.subject_id && prev.activity !== "assessment" && s.activity !== "assessment") {
        prev.minutes += s.minutes;
      } else out.push({ ...s });
    }
    out.forEach((s, i) => (s.sort_order = i));
    merged.push(...out);
  }

  const weekly = merged.reduce((a, s) => a + s.minutes, 0);
  const headline =
    input.currentAverage !== null && input.targetAverage !== null
      ? `Objectif : passer de ${fmt(input.currentAverage)}/20 à ${fmt(input.targetAverage)}/20`
      : input.targetAverage !== null
        ? `Objectif : atteindre ${fmt(input.targetAverage)}/20`
        : "Ton programme de travail personnalisé";
  rationale.unshift(`${weekly} minutes de travail réparties sur ${studyDays.length} jour${studyDays.length > 1 ? "s" : ""}.`);
  return { sessions: merged, weights, rationale, headline };
}

function fmt(n: number) {
  return Number.isInteger(n) ? String(n) : n.toFixed(1).replace(".", ",");
}

function dayName(d: number) {
  return ["", "lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi", "dimanche"][d];
}

/** Mise à jour de la maîtrise (moyenne mobile exponentielle, 0..100). */
export function updateMastery(previous: number | null, scoreRatio: number, attempts: number): number {
  const s = Math.max(0, Math.min(1, scoreRatio)) * 100;
  if (previous === null || attempts === 0) return Math.round(s);
  const alpha = attempts < 5 ? 0.35 : 0.2;
  return Math.round(previous * (1 - alpha) + s * alpha);
}
