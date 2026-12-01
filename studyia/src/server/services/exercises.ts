import "server-only";
import { serviceDb } from "@/server/db";
import type { Exercise, ExerciseAttempt, ExerciseSolution, Profile } from "@/lib/types";
import { autoGrade } from "@/lib/grading";
import { AIService } from "@/server/ai/service";
import { getProvider } from "@/server/ai/providers";
import { errors } from "@/server/api";
import { getSubject, getTopic } from "./catalog";
import { buildLearnerContext } from "./learner";
import { consumeQuota, getEntitlements, refundQuota, withQuota } from "./subscriptions";
import { recordResult } from "./progress";

/** Vue publique d'un exercice : jamais la réponse ni la correction avant tentative. */
export type PublicExercise = Exercise & { revealed_hints: string[]; last_attempt: ExerciseAttempt | null; solution?: string };

export async function generateExercises(profile: Profile, p: { subjectId: string; topicId: string; difficulty: 1 | 2 | 3; count: number }) {
  const { features } = await getEntitlements(profile.id);
  if (p.count > features.max_exercises_per_request) {
    throw errors.planRequired(`Ta formule permet de générer jusqu'à ${features.max_exercises_per_request} exercices à la fois.`);
  }
  const subject = await getSubject(p.subjectId);
  const topic = await getTopic(p.topicId);
  if (topic.subject_id !== subject.id) throw errors.badRequest("Ce chapitre n'appartient pas à cette matière.");
  if (profile.cycle && subject.cycle !== profile.cycle) throw errors.badRequest("Cette matière ne correspond pas à ton niveau.");

  const ctx = await buildLearnerContext(profile);
  const generated = await withQuota(profile.id, "exercise_generation", () =>
    AIService.generateExercises(ctx, { subjectSlug: subject.slug, subjectName: subject.name, topicTitle: topic.title, difficulty: p.difficulty, count: p.count }),
  );
  const source = getProvider().id === "mock" ? "demo" : "ai";
  const db = serviceDb();
  const now = new Date().toISOString();
  const rows = await db.insert<Exercise>(
    "exercises",
    generated.map((g) => ({
      user_id: profile.id, subject_id: subject.id, topic_id: topic.id, level_id: profile.level_id,
      difficulty: g.difficulty as 1 | 2 | 3, skill: g.skill, statement: g.statement, answer_type: g.answer_type,
      choices: g.choices ?? null, points: g.points, hint_count: g.hints.length, source,
      verification_status: "unverified" as const, hints_revealed: 0, created_at: now,
    })),
  );
  await db.insert<ExerciseSolution>(
    "exercise_solutions",
    rows.map((r, i) => ({
      exercise_id: r.id,
      expected_answer: generated[i].expected_answer,
      accepted_answers: generated[i].accepted_answers ?? [],
      hints: generated[i].hints,
      solution: generated[i].solution,
    })),
  );
  return rows.map((r) => ({ ...r, revealed_hints: [], last_attempt: null }));
}

async function loadOwned(userId: string, exerciseId: string) {
  const db = serviceDb();
  const ex = await db.selectOne<Exercise>("exercises", { eq: { id: exerciseId } });
  // Exercices personnels : propriétaire uniquement. Exercices de la banque (user_id null) : uniquement s'ils sont vérifiés.
  if (!ex || (ex.user_id !== null && ex.user_id !== userId) || (ex.user_id === null && ex.verification_status !== "verified")) {
    throw errors.notFound("Exercice introuvable.");
  }
  const sol = await db.selectOne<ExerciseSolution>("exercise_solutions", { eq: { exercise_id: exerciseId } });
  if (!sol) throw errors.notFound("Correction introuvable.");
  return { ex, sol };
}

export async function listExercises(userId: string, opts: { subjectId?: string; limit?: number } = {}): Promise<PublicExercise[]> {
  const db = serviceDb();
  const eq: Record<string, unknown> = { user_id: userId };
  if (opts.subjectId) eq.subject_id = opts.subjectId;
  const list = await db.select<Exercise>("exercises", { filter: { eq }, order: [{ column: "created_at", ascending: false }], limit: opts.limit ?? 30 });
  if (!list.length) return [];
  const attempts = await db.select<ExerciseAttempt>("exercise_attempts", {
    filter: { eq: { user_id: userId }, in: { exercise_id: list.map((e) => e.id) } },
    order: [{ column: "created_at", ascending: false }],
  });
  const sols = await db.select<ExerciseSolution>("exercise_solutions", { filter: { in: { exercise_id: list.map((e) => e.id) } } });
  return list.map((e) => {
    const last = attempts.find((a) => a.exercise_id === e.id) ?? null;
    const sol = sols.find((s) => s.exercise_id === e.id);
    const hintsUsed = Math.max(0, e.hints_revealed ?? 0, ...attempts.filter((a) => a.exercise_id === e.id).map((a) => a.hints_used));
    return {
      ...e,
      last_attempt: last,
      revealed_hints: sol ? sol.hints.slice(0, hintsUsed) : [],
      ...(last && sol ? { solution: sol.solution } : {}),
    };
  });
}

/** Révèle les indices un par un ; le nombre d'indices vus est enregistré en base (pris en compte dans la note). */
export async function revealHint(userId: string, exerciseId: string, index: number) {
  const { ex, sol } = await loadOwned(userId, exerciseId);
  if (index < 0 || index >= sol.hints.length) throw errors.badRequest("Plus d'indice disponible.");
  if (index > (ex.hints_revealed ?? 0)) throw errors.badRequest("Découvre les indices dans l'ordre.");
  if (ex.user_id === userId && index + 1 > (ex.hints_revealed ?? 0)) {
    await serviceDb().update<Exercise>("exercises", { eq: { id: ex.id, user_id: userId } }, { hints_revealed: index + 1 });
  }
  return { index, hint: sol.hints[index], remaining: sol.hints.length - index - 1 };
}

export async function submitAnswer(profile: Profile, exerciseId: string, answer: string, hintsUsedClient: number) {
  const { ex, sol } = await loadOwned(profile.id, exerciseId);
  const hintsUsed = Math.max(ex.hints_revealed ?? 0, Math.min(Math.max(0, hintsUsedClient), sol.hints.length));
  const auto = autoGrade(ex.answer_type, answer, sol.expected_answer, sol.accepted_answers);
  const { features } = await getEntitlements(profile.id);

  let isCorrect = auto.correct;
  let ratio = auto.correct ? 1 : 0;
  let feedback: ExerciseAttempt["feedback"];

  const needsAi = !auto.gradable || (!auto.correct && ex.answer_type === "text" && features.deep_correction && answer.trim().length > 0);
  if (needsAi && answer.trim()) {
    const ticket = await consumeQuota(profile.id, "open_correction");
    try {
      const ctx = await buildLearnerContext(profile);
      const g = await AIService.gradeAnswer(ctx, { statement: ex.statement, expected: sol.expected_answer, solution: sol.solution, answer, deep: features.deep_correction });
      isCorrect = g.is_correct;
      ratio = g.score_ratio;
      feedback = { summary: g.summary, errors: g.errors, advice: g.advice, graded_by: getProvider().id === "mock" ? "demo" : "ai" };
    } catch (e) {
      await refundQuota(ticket).catch(() => undefined);
      throw e;
    }
  } else {
    feedback = {
      summary: isCorrect
        ? hintsUsed ? `Bonne réponse ! Tu as utilisé ${hintsUsed} indice${hintsUsed > 1 ? "s" : ""} : refais un exercice similaire sans aide pour vérifier.` : "Bonne réponse, bravo ! 🎉"
        : answer.trim() ? "Ce n'est pas la bonne réponse. Lis attentivement la correction détaillée, puis réessaie un exercice similaire." : "Tu n'as pas répondu. Regarde la correction et retente ta chance.",
      graded_by: "auto",
      errors: isCorrect ? [] : [`Réponse attendue : ${sol.expected_answer}`],
    };
  }
  // Les indices réduisent légèrement la note (incitation à chercher seul).
  const score = Math.round(ex.points * ratio * (1 - Math.min(0.5, hintsUsed * 0.15)) * 100) / 100;
  const [attempt] = await serviceDb().insert<ExerciseAttempt>("exercise_attempts", {
    exercise_id: ex.id, user_id: profile.id, answer, is_correct: isCorrect, score, hints_used: hintsUsed, feedback,
  });
  await recordResult(profile.id, ex.subject_id, ex.topic_id, ratio);
  return { attempt, solution: sol.solution, expected_answer: sol.expected_answer, points: ex.points };
}
