import "server-only";
import { serviceDb } from "@/server/db";
import { updateMastery } from "@/lib/planner";
import type { UserProgress } from "@/lib/types";

async function getRow(userId: string, subjectId: string, topicId: string | null) {
  return serviceDb().selectOne<UserProgress>("user_progress", {
    eq: { user_id: userId, subject_id: subjectId, topic_id: topicId },
  });
}

async function save(userId: string, subjectId: string, topicId: string | null, patch: Partial<UserProgress>) {
  const db = serviceDb();
  const existing = await getRow(userId, subjectId, topicId);
  const now = new Date().toISOString();
  if (existing) {
    await db.update<UserProgress>("user_progress", { eq: { id: existing.id } }, { ...patch, updated_at: now });
  } else {
    await db.insert<UserProgress>("user_progress", {
      user_id: userId, subject_id: subjectId, topic_id: topicId, mastery: 0, attempts_count: 0,
      correct_count: 0, minutes_spent: 0, ...patch, updated_at: now,
    });
  }
}

/** Met à jour la maîtrise du chapitre ET la ligne « matière » (topic_id null). */
export async function recordResult(userId: string, subjectId: string, topicId: string | null, scoreRatio: number, questions = 1) {
  const targets: (string | null)[] = topicId ? [topicId, null] : [null];
  for (const t of targets) {
    const row = await getRow(userId, subjectId, t);
    const attempts = (row?.attempts_count ?? 0) + questions;
    await save(userId, subjectId, t, {
      mastery: updateMastery(row && row.attempts_count > 0 ? row.mastery : null, scoreRatio, row?.attempts_count ?? 0),
      attempts_count: attempts,
      correct_count: (row?.correct_count ?? 0) + Math.round(scoreRatio * questions),
    });
  }
}

export async function recordMinutes(userId: string, subjectId: string, topicId: string | null, minutes: number) {
  const row = await getRow(userId, subjectId, null);
  await save(userId, subjectId, null, { minutes_spent: (row?.minutes_spent ?? 0) + minutes });
  if (topicId) {
    const trow = await getRow(userId, subjectId, topicId);
    await save(userId, subjectId, topicId, { minutes_spent: (trow?.minutes_spent ?? 0) + minutes });
  }
}
