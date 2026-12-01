import "server-only";
import { randomUUID } from "node:crypto";
import { serviceDb } from "@/server/db";
import type { Assessment, AssessmentAnswerKey, AssessmentAttempt, Profile, QuestionResult } from "@/lib/types";
import { autoGrade, toScore20 } from "@/lib/grading";
import { AIService } from "@/server/ai/service";
import { getProvider } from "@/server/ai/providers";
import { errors } from "@/server/api";
import { getSubject, getTopic } from "./catalog";
import { buildLearnerContext } from "./learner";
import { consumeQuota, getEntitlements, refundQuota, withQuota } from "./subscriptions";
import { recordResult } from "./progress";

export const STANDARD_ASSESSMENT = { difficulty: 2 as const, durationMinutes: 20, questionCount: 10 };
const GRACE_SECONDS = 60;

export async function generateAssessment(profile: Profile, p: { subjectId: string; topicId: string; difficulty: 1 | 2 | 3; durationMinutes: number; questionCount: number }) {
  const { features } = await getEntitlements(profile.id);
  // Sans « évaluations personnalisées », format standard imposé côté serveur.
  const params = features.custom_assessments
    ? p
    : { ...p, difficulty: STANDARD_ASSESSMENT.difficulty, durationMinutes: STANDARD_ASSESSMENT.durationMinutes, questionCount: Math.min(STANDARD_ASSESSMENT.questionCount, features.max_assessment_questions) };
  if (params.questionCount > features.max_assessment_questions) {
    throw errors.planRequired(`Ta formule permet jusqu'à ${features.max_assessment_questions} questions par évaluation.`);
  }
  const subject = await getSubject(params.subjectId);
  const topic = await getTopic(params.topicId);
  if (topic.subject_id !== subject.id) throw errors.badRequest("Ce chapitre n'appartient pas à cette matière.");

  const ctx = await buildLearnerContext(profile);
  const gen = await withQuota(profile.id, "assessment_generation", () =>
    AIService.generateAssessment(ctx, { subjectSlug: subject.slug, subjectName: subject.name, topicTitle: topic.title, difficulty: params.difficulty, questionCount: params.questionCount, durationMinutes: params.durationMinutes }),
  );
  const questions = gen.questions.map((q) => ({ id: randomUUID(), statement: q.statement, answer_type: q.answer_type, choices: q.choices ?? null, points: q.points, skill: q.skill }));
  const db = serviceDb();
  const [assessment] = await db.insert<Assessment>("assessments", {
    user_id: profile.id, subject_id: subject.id, topic_id: topic.id, title: gen.title, difficulty: params.difficulty,
    duration_minutes: params.durationMinutes, questions, total_points: questions.reduce((a, q) => a + q.points, 0),
    source: getProvider().id === "mock" ? "demo" : "ai",
  });
  await db.insert<{ assessment_id: string; keys: AssessmentAnswerKey[] }>("assessment_answer_keys", {
    assessment_id: assessment.id,
    keys: gen.questions.map((q, i) => ({ question_id: questions[i].id, expected_answer: q.expected_answer, accepted_answers: q.accepted_answers ?? [], solution: q.solution })),
  });
  return assessment;
}

export async function getAssessment(userId: string, id: string) {
  const a = await serviceDb().selectOne<Assessment>("assessments", { eq: { id, user_id: userId } });
  if (!a) throw errors.notFound("Évaluation introuvable.");
  return a;
}

export async function listAssessments(userId: string) {
  const db = serviceDb();
  const list = await db.select<Assessment>("assessments", { filter: { eq: { user_id: userId } }, order: [{ column: "created_at", ascending: false }], limit: 50 });
  const attempts = list.length ? await db.select<AssessmentAttempt>("assessment_attempts", { filter: { eq: { user_id: userId }, in: { assessment_id: list.map((a) => a.id) } } }) : [];
  return list.map((a) => ({ ...a, attempt: attempts.find((t) => t.assessment_id === a.id) ?? null }));
}

/** Démarre (ou reprend) la tentative : l'heure de début est fixée par le serveur. */
export async function startAttempt(userId: string, assessmentId: string) {
  await getAssessment(userId, assessmentId);
  const db = serviceDb();
  const existing = await db.selectOne<AssessmentAttempt>("assessment_attempts", { eq: { assessment_id: assessmentId, user_id: userId } });
  if (existing) return existing;
  const [attempt] = await db.insert<AssessmentAttempt>("assessment_attempts", {
    assessment_id: assessmentId, user_id: userId, status: "in_progress", started_at: new Date().toISOString(),
    submitted_at: null, answers: {}, results: null, points_earned: null, score_20: null, analysis: null,
  });
  return attempt;
}

export async function submitAttempt(profile: Profile, assessmentId: string, answers: Record<string, string>) {
  const db = serviceDb();
  const assessment = await getAssessment(profile.id, assessmentId);
  const attempt = await db.selectOne<AssessmentAttempt>("assessment_attempts", { eq: { assessment_id: assessmentId, user_id: profile.id } });
  if (!attempt) throw errors.badRequest("L'évaluation n'a pas été démarrée.");
  if (attempt.status === "submitted") throw errors.badRequest("Cette évaluation a déjà été rendue.");
  const keyRow = await db.selectOne<{ assessment_id: string; keys: AssessmentAnswerKey[] }>("assessment_answer_keys", { eq: { assessment_id: assessmentId } });
  if (!keyRow) throw errors.notFound("Corrigé introuvable.");

  const { features } = await getEntitlements(profile.id);
  const elapsed = Math.round((Date.now() - new Date(attempt.started_at).getTime()) / 1000);
  const overTime = elapsed > assessment.duration_minutes * 60 + GRACE_SECONDS;
  const ctx = await buildLearnerContext(profile);

  // Les questions ouvertes sont corrigées par l'IA (un seul débit de crédits pour l'ensemble).
  const openQs = assessment.questions.filter((q) => {
    const k = keyRow.keys.find((x) => x.question_id === q.id);
    return k && !autoGrade(q.answer_type, answers[q.id] ?? "", k.expected_answer, k.accepted_answers).gradable && (answers[q.id] ?? "").trim();
  });
  const ticket = openQs.length ? await consumeQuota(profile.id, "open_correction") : null;

  let results: QuestionResult[];
  try {
    results = await Promise.all(
      assessment.questions.map(async (q) => {
        const k = keyRow.keys.find((x) => x.question_id === q.id)!;
        const answer = (answers[q.id] ?? "").slice(0, 6000);
        const auto = autoGrade(q.answer_type, answer, k.expected_answer, k.accepted_answers);
        if (auto.gradable) {
          return { question_id: q.id, answer, points: q.points, points_earned: auto.correct ? q.points : 0, is_correct: auto.correct, feedback: auto.correct ? "Bonne réponse." : answer.trim() ? `Réponse attendue : ${k.expected_answer}` : "Pas de réponse.", solution: k.solution };
        }
        if (!answer.trim()) return { question_id: q.id, answer, points: q.points, points_earned: 0, is_correct: false, feedback: "Pas de réponse.", solution: k.solution };
        const g = await AIService.gradeAnswer(ctx, { statement: q.statement, expected: k.expected_answer, solution: k.solution, answer, deep: features.deep_correction });
        return { question_id: q.id, answer, points: q.points, points_earned: Math.round(q.points * g.score_ratio * 2) / 2, is_correct: g.is_correct, feedback: g.summary, solution: k.solution };
      }),
    );
  } catch (e) {
    if (ticket) await refundQuota(ticket).catch(() => undefined);
    throw e;
  }

  const earned = results.reduce((a, r) => a + r.points_earned, 0);
  const score20 = toScore20(earned, assessment.total_points);
  const subject = await getSubject(assessment.subject_id);
  const topic = assessment.topic_id ? await getTopic(assessment.topic_id) : null;

  // Analyse : détaillée (IA) pour les formules qui l'incluent, sinon synthèse calculée localement.
  let analysisCore;
  const analysisInput = {
    subjectName: subject.name, topicTitle: topic?.title ?? "", score20, overTime, detailed: features.detailed_analysis,
    results: results.map((r) => {
      const q = assessment.questions.find((x) => x.id === r.question_id)!;
      return { statement: q.statement, skill: q.skill, answer: r.answer, ratio: r.points ? r.points_earned / r.points : 0, solution: r.solution };
    }),
  };
  if (features.detailed_analysis) {
    try {
      analysisCore = await withQuota(profile.id, "assessment_analysis", () => AIService.analyzeAssessment(ctx, analysisInput));
    } catch (e) {
      console.warn("[assessment] analyse IA indisponible, synthèse locale utilisée", e);
    }
  }
  if (!analysisCore) {
    const { demoAnalysis } = await import("@/server/ai/demo");
    analysisCore = demoAnalysis(analysisInput.results, score20);
  }

  const [saved] = await db.update<AssessmentAttempt>("assessment_attempts", { eq: { id: attempt.id, user_id: profile.id } }, {
    status: "submitted", submitted_at: new Date().toISOString(), answers, results, points_earned: earned, score_20: score20,
    analysis: { ...analysisCore, time_used_seconds: elapsed, over_time: overTime },
  });
  await recordResult(profile.id, assessment.subject_id, assessment.topic_id, earned / Math.max(1, assessment.total_points), Math.max(1, Math.round(assessment.questions.length / 2)));
  return saved;
}

export async function getResult(userId: string, assessmentId: string) {
  const assessment = await getAssessment(userId, assessmentId);
  const attempt = await serviceDb().selectOne<AssessmentAttempt>("assessment_attempts", { eq: { assessment_id: assessmentId, user_id: userId } });
  return { assessment, attempt };
}
