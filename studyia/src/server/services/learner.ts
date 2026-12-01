import "server-only";
import { serviceDb } from "@/server/db";
import type { AssessmentAttempt, Assessment, CurriculumTopic, LearningGoal, Profile, Subject } from "@/lib/types";
import type { LearnerContext } from "@/server/ai/service";
import { CYCLE_LABEL, getLevel } from "./catalog";

export async function getGoals(userId: string) {
  return serviceDb().select<LearningGoal>("learning_goals", { filter: { eq: { user_id: userId } } });
}

export async function getChosenSubjects(userId: string): Promise<Subject[]> {
  const goals = await getGoals(userId);
  const ids = [...new Set(goals.filter((g) => g.kind === "subject").map((g) => g.subject_id))];
  if (!ids.length) return [];
  return serviceDb().select<Subject>("subjects", { filter: { in: { id: ids } }, order: [{ column: "sort_order" }] });
}

export async function getDifficultyTopics(userId: string): Promise<CurriculumTopic[]> {
  const goals = await getGoals(userId);
  const ids = goals.filter((g) => g.kind === "difficulty" && g.topic_id).map((g) => g.topic_id as string);
  if (!ids.length) return [];
  return serviceDb().select<CurriculumTopic>("curriculum_topics", { filter: { in: { id: ids } } });
}

/**
 * Contexte transmis à l'IA : strictement scolaire, sans identifiant ni e-mail (minimisation des données).
 */
export async function buildLearnerContext(profile: Profile): Promise<LearnerContext> {
  const [level, subjects, difficulties, attempts] = await Promise.all([
    profile.level_id ? getLevel(profile.level_id) : null,
    getChosenSubjects(profile.id),
    getDifficultyTopics(profile.id),
    serviceDb().select<AssessmentAttempt>("assessment_attempts", {
      filter: { eq: { user_id: profile.id, status: "submitted" } },
      order: [{ column: "submitted_at", ascending: false }],
      limit: 6,
    }),
  ]);
  let recent: string[] = [];
  if (attempts.length) {
    const assessments = await serviceDb().select<Assessment>("assessments", { filter: { in: { id: attempts.map((a) => a.assessment_id) } } });
    recent = attempts.map((a) => {
      const as = assessments.find((x) => x.id === a.assessment_id);
      return `${as?.title ?? "Évaluation"} : ${a.score_20}/20`;
    });
  }
  return {
    levelLabel: level?.label ?? "niveau non précisé",
    cycleLabel: profile.cycle ? CYCLE_LABEL[profile.cycle] : "",
    subjects: subjects.map((s) => s.name),
    difficulties: difficulties.map((t) => t.title),
    currentAverage: profile.current_average,
    targetAverage: profile.target_average,
    recentResults: recent,
  };
}
