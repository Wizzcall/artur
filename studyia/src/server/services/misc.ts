import "server-only";
import { serviceDb } from "@/server/db";
import type { Profile, Report, RevisionSheet } from "@/lib/types";
import { AIService } from "@/server/ai/service";
import { errors } from "@/server/api";
import { getSubject, getTopic } from "./catalog";
import { buildLearnerContext } from "./learner";
import { getEntitlements, requireFeature, withQuota } from "./subscriptions";

// ---------- Fiches de révision (Expert / Maximum) ----------

export async function createRevisionSheet(profile: Profile, subjectId: string, topicId: string) {
  const { features } = await getEntitlements(profile.id);
  requireFeature(features, "revision_sheets", "Les fiches de révision avancées");
  const subject = await getSubject(subjectId);
  const topic = await getTopic(topicId);
  if (topic.subject_id !== subject.id) throw errors.badRequest("Ce chapitre n'appartient pas à cette matière.");
  const ctx = await buildLearnerContext(profile);
  const sheet = await withQuota(profile.id, "revision_sheet", () => AIService.revisionSheet(ctx, { subjectName: subject.name, topicTitle: topic.title }));
  const { title, ...content } = sheet;
  const [row] = await serviceDb().insert<RevisionSheet>("revision_sheets", { user_id: profile.id, subject_id: subject.id, topic_id: topic.id, title, content });
  return row;
}

export async function listRevisionSheets(userId: string) {
  return serviceDb().select<RevisionSheet>("revision_sheets", { filter: { eq: { user_id: userId } }, order: [{ column: "created_at", ascending: false }], limit: 50 });
}

export async function deleteRevisionSheet(userId: string, id: string) {
  await serviceDb().delete("revision_sheets", { eq: { id, user_id: userId } });
}

// ---------- Signalements ----------

export async function createReport(userId: string, input: { targetType: Report["target_type"]; targetId?: string | null; reason: string; excerpt?: string | null }) {
  const since = new Date(Date.now() - 3600_000).toISOString();
  const recent = await serviceDb().count("reports", { eq: { user_id: userId }, gte: { created_at: since } });
  if (recent >= 10) throw errors.rateLimited();
  const [row] = await serviceDb().insert<Report>("reports", {
    user_id: userId, target_type: input.targetType, target_id: input.targetId ?? null, reason: input.reason,
    excerpt: input.excerpt?.slice(0, 2000) ?? null, status: "open", admin_note: null, resolved_at: null,
  });
  return row;
}
