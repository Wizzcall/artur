import "server-only";
import { serviceDb } from "@/server/db";
import type { Assessment, AssessmentAttempt, CurriculumTopic, Exercise, ExerciseAttempt, Profile, StudySession, Subject, UsageEvent, UserProgress } from "@/lib/types";
import { getChosenSubjects } from "./learner";
import { getActivePlan, todayIso } from "./study-plan";

export interface Badge {
  code: string;
  title: string;
  description: string;
  earned: boolean;
  progress: number; // 0..1
}

function startOfWeek(d = new Date()) {
  const x = new Date(d);
  const day = x.getDay() === 0 ? 7 : x.getDay();
  x.setHours(0, 0, 0, 0);
  x.setDate(x.getDate() - (day - 1));
  return x;
}

const dayKey = (iso: string) => iso.slice(0, 10);

export function computeStreak(activityDays: Set<string>, today = new Date()): number {
  let streak = 0;
  const d = new Date(today);
  if (!activityDays.has(dayKey(d.toISOString()))) d.setDate(d.getDate() - 1); // la série reste valable jusqu'à ce soir
  while (activityDays.has(dayKey(d.toISOString()))) {
    streak++;
    d.setDate(d.getDate() - 1);
  }
  return streak;
}

export async function getDashboard(profile: Profile) {
  const db = serviceDb();
  const uid = profile.id;
  const since30 = new Date(Date.now() - 30 * 86400_000).toISOString();
  const [subjects, progress, exAttempts, asAttempts, plan, usage] = await Promise.all([
    getChosenSubjects(uid),
    db.select<UserProgress>("user_progress", { filter: { eq: { user_id: uid } } }),
    db.select<ExerciseAttempt>("exercise_attempts", { filter: { eq: { user_id: uid } }, order: [{ column: "created_at", ascending: false }], limit: 500 }),
    db.select<AssessmentAttempt>("assessment_attempts", { filter: { eq: { user_id: uid, status: "submitted" } }, order: [{ column: "submitted_at", ascending: false }], limit: 100 }),
    getActivePlan(uid),
    db.select<UsageEvent>("usage_events", { filter: { eq: { user_id: uid, kind: "tutor" }, gte: { created_at: since30 } } }),
  ]);
  const allSubjects = await db.select<Subject>("subjects", { filter: { in: { id: [...new Set([...subjects.map((s) => s.id), ...progress.map((p) => p.subject_id)])] } } });
  const subjectName = (id: string | null) => allSubjects.find((s) => s.id === id)?.name ?? "Évaluation";

  // Temps travaillé cette semaine : séances cochées + temps estimé des évaluations rendues.
  const weekStart = startOfWeek().toISOString();
  const doneSessions = (plan?.sessions ?? []).filter((s) => s.status === "done" && s.completed_at && s.completed_at >= weekStart);
  const weekAssess = asAttempts.filter((a) => a.submitted_at && a.submitted_at >= weekStart);
  const weekMinutes =
    doneSessions.reduce((a, s) => a + s.minutes, 0) +
    Math.round(weekAssess.reduce((a, t) => a + (t.analysis?.time_used_seconds ?? 0), 0) / 60);

  // Maîtrise par matière (lignes topic_id = null)
  const subjectRows = progress.filter((p) => p.topic_id === null);
  const mastery = subjects.map((s) => {
    const row = subjectRows.find((r) => r.subject_id === s.id);
    return { subject_id: s.id, name: s.name, color: s.color, mastery: row?.attempts_count ? row.mastery : null, attempts: row?.attempts_count ?? 0, minutes: row?.minutes_spent ?? 0 };
  });
  const mastered = mastery.filter((m) => m.mastery !== null && m.mastery >= 70 && m.attempts >= 5);
  const toImprove = mastery.filter((m) => m.mastery !== null && m.mastery < 50);

  // Activité des 14 derniers jours
  const days: { date: string; exercises: number; correct: number }[] = [];
  for (let i = 13; i >= 0; i--) {
    const d = new Date(Date.now() - i * 86400_000).toISOString().slice(0, 10);
    const list = exAttempts.filter((a) => dayKey(a.created_at) === d);
    days.push({ date: d, exercises: list.length, correct: list.filter((a) => a.is_correct).length });
  }

  // Scores des évaluations
  const assessments = asAttempts.length ? await db.select<Assessment>("assessments", { filter: { in: { id: asAttempts.map((a) => a.assessment_id) } } }) : [];
  const scores = [...asAttempts].reverse().map((a) => {
    const as = assessments.find((x) => x.id === a.assessment_id);
    return { date: (a.submitted_at ?? a.created_at).slice(0, 10), score: a.score_20 ?? 0, title: as?.title ?? "", subject: subjectName(as?.subject_id ?? null) };
  });
  const practiceAverage = scores.length ? Math.round((scores.slice(-5).reduce((a, s) => a + s.score, 0) / Math.min(5, scores.length)) * 10) / 10 : null;

  // Dernières corrections
  const recentEx = exAttempts.slice(0, 6);
  const exs = recentEx.length ? await db.select<Exercise>("exercises", { filter: { in: { id: recentEx.map((a) => a.exercise_id) } } }) : [];
  const corrections = [
    ...recentEx.map((a) => {
      const e = exs.find((x) => x.id === a.exercise_id);
      return { kind: "exercise" as const, id: a.exercise_id, title: e?.skill ?? "Exercice", subject: subjectName(e?.subject_id ?? null), date: a.created_at, result: a.is_correct ? "Réussi" : "À revoir", ok: Boolean(a.is_correct) };
    }),
    ...asAttempts.slice(0, 4).map((a) => {
      const as = assessments.find((x) => x.id === a.assessment_id);
      return { kind: "assessment" as const, id: a.assessment_id, title: as?.title ?? "Évaluation", subject: subjectName(as?.subject_id ?? null), date: a.submitted_at ?? a.created_at, result: `${String(a.score_20).replace(".", ",")}/20`, ok: (a.score_20 ?? 0) >= 10 };
    }),
  ].sort((a, b) => b.date.localeCompare(a.date)).slice(0, 6);

  // Planning du jour
  const today = todayIso();
  const topicIds = (plan?.sessions ?? []).map((s) => s.topic_id).filter(Boolean) as string[];
  const topics = topicIds.length ? await db.select<CurriculumTopic>("curriculum_topics", { filter: { in: { id: topicIds } } }) : [];
  const todaySessions = (plan?.sessions ?? []).filter((s) => s.day_of_week === today).map((s: StudySession) => ({
    ...s, subject_name: s.subject_id ? subjectName(s.subject_id) : "Évaluation d'entraînement", topic_title: topics.find((t) => t.id === s.topic_id)?.title ?? null,
  }));

  // Badges pédagogiques
  const activity = new Set<string>([...exAttempts.map((a) => dayKey(a.created_at)), ...asAttempts.map((a) => dayKey(a.submitted_at ?? a.created_at)), ...(plan?.sessions ?? []).filter((s) => s.completed_at).map((s) => dayKey(s.completed_at!))]);
  const streak = computeStreak(activity);
  const exCount = exAttempts.length;
  const correctCount = exAttempts.filter((a) => a.is_correct).length;
  const sessionsDone = (plan?.sessions ?? []).filter((s) => s.status === "done").length;
  const best = Math.max(0, ...asAttempts.map((a) => a.score_20 ?? 0));
  const b = (code: string, title: string, description: string, value: number, target: number): Badge => ({ code, title, description, earned: value >= target, progress: Math.min(1, value / target) });
  const badges: Badge[] = [
    b("first-step", "Premier pas", "Réaliser ton premier exercice", exCount, 1),
    b("ten", "Bien lancé", "Réaliser 10 exercices", exCount, 10),
    b("fifty", "Infatigable", "Réaliser 50 exercices", exCount, 50),
    b("accurate", "Précision", "Réussir 25 exercices", correctCount, 25),
    b("streak3", "Régularité", "Travailler 3 jours d'affilée", streak, 3),
    b("streak7", "Une semaine complète", "Travailler 7 jours d'affilée", streak, 7),
    b("assessment", "Premier contrôle", "Terminer une évaluation d'entraînement", asAttempts.length, 1),
    b("honors", "Mention", "Obtenir au moins 16/20 à une évaluation", best, 16),
    b("planner", "Organisé", "Valider 5 séances de ton programme", sessionsDone, 5),
    b("curious", "Curieux", "Poser 10 questions au professeur IA (30 derniers jours)", usage.length, 10),
  ];

  return {
    currentAverage: profile.current_average,
    targetAverage: profile.target_average,
    practiceAverage,
    weekMinutes,
    weeklyGoalMinutes: plan?.plan.summary.weekly_minutes ?? null,
    exercisesCount: exCount,
    exercisesCorrect: correctCount,
    assessmentsCount: asAttempts.length,
    mastery,
    mastered,
    toImprove,
    activity: days,
    scores,
    corrections,
    todaySessions,
    badges,
    streak,
  };
}

/** Suivi avancé (formule Maximum) : maîtrise par chapitre. */
export async function getTopicMastery(userId: string) {
  const db = serviceDb();
  const rows = await db.select<UserProgress>("user_progress", { filter: { eq: { user_id: userId } } });
  const topicRows = rows.filter((r) => r.topic_id);
  if (!topicRows.length) return [];
  const topics = await db.select<CurriculumTopic>("curriculum_topics", { filter: { in: { id: topicRows.map((r) => r.topic_id!) } } });
  const subjects = await db.select<Subject>("subjects", { filter: { in: { id: topicRows.map((r) => r.subject_id) } } });
  return topicRows
    .map((r) => ({ topic: topics.find((t) => t.id === r.topic_id)?.title ?? "", subject: subjects.find((s) => s.id === r.subject_id)?.name ?? "", mastery: r.mastery, attempts: r.attempts_count, minutes: r.minutes_spent }))
    .sort((a, b) => a.mastery - b.mastery);
}
