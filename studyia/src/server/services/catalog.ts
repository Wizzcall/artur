import "server-only";
import { serviceDb } from "@/server/db";
import type { Cycle, CurriculumTopic, CurriculumUnit, SchoolLevel, Subject } from "@/lib/types";
import { errors } from "@/server/api";

export const CYCLE_LABEL: Record<Cycle, string> = { college: "Collège", lycee: "Lycée", universite: "Université" };

export async function listLevels(includeInactive = false) {
  return serviceDb().select<SchoolLevel>("school_levels", {
    filter: includeInactive ? undefined : { eq: { is_active: true } },
    order: [{ column: "sort_order" }],
  });
}

export async function getLevel(id: string) {
  return serviceDb().selectOne<SchoolLevel>("school_levels", { eq: { id } });
}

export async function listSubjects(cycle?: Cycle, includeInactive = false) {
  const eq: Record<string, unknown> = {};
  if (cycle) eq.cycle = cycle;
  if (!includeInactive) eq.is_active = true;
  return serviceDb().select<Subject>("subjects", { filter: { eq }, order: [{ column: "cycle" }, { column: "sort_order" }] });
}

export async function getSubject(id: string) {
  const s = await serviceDb().selectOne<Subject>("subjects", { eq: { id } });
  if (!s) throw errors.notFound("Matière introuvable.");
  return s;
}

/** Chapitres d'une matière visibles pour un niveau : ceux du niveau + ceux communs au cycle. */
export async function listTopics(subjectId: string, levelId?: string | null) {
  const all = await serviceDb().select<CurriculumTopic>("curriculum_topics", {
    filter: { eq: { subject_id: subjectId } },
    order: [{ column: "sort_order" }],
  });
  return levelId ? all.filter((t) => t.level_id === null || t.level_id === levelId) : all;
}

export async function listTopicsForSubjects(subjectIds: string[], levelId?: string | null) {
  if (!subjectIds.length) return [];
  const all = await serviceDb().select<CurriculumTopic>("curriculum_topics", {
    filter: { in: { subject_id: subjectIds } },
    order: [{ column: "sort_order" }],
  });
  return levelId ? all.filter((t) => t.level_id === null || t.level_id === levelId) : all;
}

export async function getTopic(id: string) {
  const t = await serviceDb().selectOne<CurriculumTopic>("curriculum_topics", { eq: { id } });
  if (!t) throw errors.notFound("Chapitre introuvable.");
  return t;
}

export async function listUnits(topicId: string) {
  return serviceDb().select<CurriculumUnit>("curriculum_units", { filter: { eq: { topic_id: topicId } }, order: [{ column: "sort_order" }] });
}
