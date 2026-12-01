import "server-only";
import { serviceDb } from "@/server/db";
import { buildWeeklyPlan } from "@/lib/planner";
import { DAY_NAMES } from "@/lib/plans";
import type { CurriculumTopic, Profile, StudyPlan, StudySession, Subject, UserProgress } from "@/lib/types";
import { getChosenSubjects, getGoals, buildLearnerContext } from "./learner";
import { getEntitlements, withQuota } from "./subscriptions";
import { AIService } from "@/server/ai/service";
import { errors } from "@/server/api";

export async function getActivePlan(userId: string) {
  const plan = await serviceDb().selectOne<StudyPlan>("study_plans", { eq: { user_id: userId, status: "active" } });
  if (!plan) return null;
  const sessions = await serviceDb().select<StudySession>("study_sessions", {
    filter: { eq: { plan_id: plan.id } },
    order: [{ column: "day_of_week" }, { column: "sort_order" }],
  });
  return { plan, sessions };
}

/**
 * Génère (ou régénère) le programme. mode "adaptive" : prend en compte la maîtrise mesurée
 * (réservé aux formules avec programme adaptatif). Les séances déjà faites cette semaine sont conservées dans l'historique.
 */
export async function generatePlan(profile: Profile, mode: "initial" | "adaptive" = "initial") {
  const db = serviceDb();
  const { features } = await getEntitlements(profile.id);
  if (mode === "adaptive" && !features.adaptive_plan) {
    throw errors.planRequired("Le programme adaptatif est disponible avec les formules Expert et Maximum.");
  }
  const subjects = await getChosenSubjects(profile.id);
  const goals = await getGoals(profile.id);
  const progress = mode === "adaptive" ? await db.select<UserProgress>("user_progress", { filter: { eq: { user_id: profile.id } } }) : [];

  const out = buildWeeklyPlan({
    dailyMinutes: profile.daily_minutes ?? 30,
    studyDays: profile.study_days?.length ? profile.study_days : [1, 2, 3, 4, 5, 6],
    currentAverage: profile.current_average,
    targetAverage: profile.target_average,
    includeWeeklyAssessment: true,
    subjects: subjects.map((s) => {
      const rows = progress.filter((p) => p.subject_id === s.id && p.attempts_count > 0);
      const mastery = rows.length ? rows.reduce((a, p) => a + p.mastery, 0) / rows.length : null;
      // en mode adaptatif, les chapitres les moins maîtrisés passent en tête
      const diffs = goals.filter((g) => g.kind === "difficulty" && g.subject_id === s.id && g.topic_id).map((g) => g.topic_id as string);
      const weakTopics = rows.filter((p) => p.topic_id && p.mastery < 60).sort((a, b) => a.mastery - b.mastery).map((p) => p.topic_id as string);
      return { id: s.id, name: s.name, mastery, difficultyTopicIds: [...new Set([...weakTopics, ...diffs])] };
    }),
  });

  await db.update<StudyPlan>("study_plans", { eq: { user_id: profile.id, status: "active" } }, { status: "archived" });
  const [plan] = await db.insert<StudyPlan>("study_plans", {
    user_id: profile.id,
    status: "active",
    generated_by: mode === "adaptive" ? "adaptive" : "algorithm",
    summary: {
      headline: out.headline,
      current_average: profile.current_average,
      target_average: profile.target_average,
      daily_minutes: profile.daily_minutes ?? 30,
      weekly_minutes: out.sessions.reduce((a, s) => a + s.minutes, 0),
      rationale: mode === "adaptive" ? ["Programme ajusté selon tes derniers résultats.", ...out.rationale] : out.rationale,
    },
  });
  if (out.sessions.length) {
    await db.insert<StudySession>(
      "study_sessions",
      out.sessions.map((s) => ({ ...s, plan_id: plan.id, user_id: profile.id, status: "planned" as const, objective: null, completed_at: null })),
    );
  }
  return getActivePlan(profile.id);
}

export async function addAiObjectives(profile: Profile) {
  const { features } = await getEntitlements(profile.id);
  if (!features.ai_session_objectives) throw errors.planRequired("Les objectifs de séance rédigés par l'IA sont inclus dans la formule Maximum.");
  const active = await getActivePlan(profile.id);
  if (!active) throw errors.notFound("Aucun programme actif.");
  const subjects = await serviceDb().select<Subject>("subjects", { filter: { in: { id: active.sessions.map((s) => s.subject_id).filter(Boolean) as string[] } } });
  const topics = await serviceDb().select<CurriculumTopic>("curriculum_topics", { filter: { in: { id: active.sessions.map((s) => s.topic_id).filter(Boolean) as string[] } } });
  const ctx = await buildLearnerContext(profile);
  const objectives = await withQuota(profile.id, "plan_objectives", () =>
    AIService.sessionObjectives(
      ctx,
      active.sessions.map((s, index) => ({
        index,
        day: DAY_NAMES[s.day_of_week],
        subject: s.subject_id ? subjects.find((x) => x.id === s.subject_id)?.name ?? "" : "Évaluation d'entraînement",
        topic: s.topic_id ? topics.find((t) => t.id === s.topic_id)?.title ?? null : null,
        minutes: s.minutes,
        activity: s.activity,
      })),
    ),
  );
  for (const [index, objective] of objectives) {
    const s = active.sessions[index];
    if (s) await serviceDb().update<StudySession>("study_sessions", { eq: { id: s.id, user_id: profile.id } }, { objective });
  }
  return getActivePlan(profile.id);
}

export async function updateSession(userId: string, sessionId: string, patch: Partial<Pick<StudySession, "status" | "minutes" | "day_of_week" | "subject_id" | "topic_id" | "activity">>) {
  const db = serviceDb();
  const s = await db.selectOne<StudySession>("study_sessions", { eq: { id: sessionId, user_id: userId } });
  if (!s) throw errors.notFound("Séance introuvable.");
  const update: Partial<StudySession> = { ...patch };
  if (patch.status === "done" && s.status !== "done") update.completed_at = new Date().toISOString();
  if (patch.status && patch.status !== "done") update.completed_at = null;
  const [row] = await db.update<StudySession>("study_sessions", { eq: { id: sessionId, user_id: userId } }, update);
  if (patch.status === "done" && s.status !== "done" && s.subject_id) {
    const { recordMinutes } = await import("./progress");
    await recordMinutes(userId, s.subject_id, s.topic_id, s.minutes);
  }
  return row;
}

export async function addSession(userId: string, input: { day_of_week: number; subject_id: string | null; topic_id: string | null; minutes: number; activity: StudySession["activity"] }) {
  const active = await getActivePlan(userId);
  if (!active) throw errors.notFound("Aucun programme actif.");
  const order = active.sessions.filter((s) => s.day_of_week === input.day_of_week).length;
  const [row] = await serviceDb().insert<StudySession>("study_sessions", {
    ...input, plan_id: active.plan.id, user_id: userId, status: "planned", objective: null, completed_at: null, sort_order: order,
  });
  await serviceDb().update<StudyPlan>("study_plans", { eq: { id: active.plan.id, user_id: userId } }, { generated_by: "manual" });
  return row;
}

export async function deleteSession(userId: string, sessionId: string) {
  await serviceDb().delete("study_sessions", { eq: { id: sessionId, user_id: userId } });
}

/** Séances du jour (jour ISO : 1 = lundi). */
export function todayIso(d = new Date()) {
  const day = d.getDay();
  return day === 0 ? 7 : day;
}
