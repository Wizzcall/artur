import "server-only";
import { serviceDb } from "@/server/db";
import type { CurriculumTopic, LearningGoal, Profile, SchoolLevel, Subject } from "@/lib/types";
import type { OnboardingInput } from "@/lib/validation";
import { errors } from "@/server/api";
import { generatePlan } from "./study-plan";

export async function completeOnboarding(profile: Profile, input: OnboardingInput) {
  const db = serviceDb();
  const level = await db.selectOne<SchoolLevel>("school_levels", { eq: { id: input.levelId, is_active: true } });
  if (!level || level.cycle !== input.cycle) throw errors.badRequest("Classe invalide pour ce niveau scolaire.");

  const subjects = await db.select<Subject>("subjects", { filter: { in: { id: input.subjectIds }, eq: { is_active: true } } });
  if (subjects.length !== new Set(input.subjectIds).size || subjects.some((s) => s.cycle !== input.cycle)) {
    throw errors.badRequest("Une ou plusieurs matières ne correspondent pas à ton niveau.");
  }
  const topics = input.difficultyTopicIds.length
    ? await db.select<CurriculumTopic>("curriculum_topics", { filter: { in: { id: input.difficultyTopicIds } } })
    : [];
  if (topics.some((t) => !input.subjectIds.includes(t.subject_id))) {
    throw errors.badRequest("Les difficultés doivent concerner les matières choisies.");
  }

  const now = new Date().toISOString();
  const [updated] = await db.update<Profile>("profiles", { eq: { id: profile.id } }, {
    cycle: input.cycle,
    level_id: input.levelId,
    current_average: input.currentAverage,
    target_average: input.targetAverage,
    daily_minutes: input.dailyMinutes,
    display_name: input.displayName?.trim() || null,
    onboarding_completed: true,
    updated_at: now,
  });

  await db.delete("learning_goals", { eq: { user_id: profile.id } });
  const goals: Partial<LearningGoal>[] = [
    ...subjects.map((s) => ({ user_id: profile.id, kind: "subject" as const, subject_id: s.id, topic_id: null })),
    ...topics.map((t) => ({ user_id: profile.id, kind: "difficulty" as const, subject_id: t.subject_id, topic_id: t.id })),
  ];
  await db.insert<LearningGoal>("learning_goals", goals);

  return generatePlan(updated, "initial");
}
