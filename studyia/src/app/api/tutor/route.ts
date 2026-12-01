import { parseBody, rateLimit, userRoute } from "@/server/api";
import { tutorRequestSchema } from "@/lib/validation";
import { AIService } from "@/server/ai/service";
import { buildLearnerContext } from "@/server/services/learner";
import { getSubject } from "@/server/services/catalog";
import { getUsageSummary, withQuota } from "@/server/services/subscriptions";

/** Les conversations ne sont pas stockées côté serveur : seul l'historique envoyé par le navigateur est utilisé. */
export const POST = userRoute(async (req, { profile }) => {
  rateLimit(`ai:${profile.id}`);
  const body = await parseBody(req, tutorRequestSchema);
  const ctx = await buildLearnerContext(profile);
  const subject = body.subjectId ? await getSubject(body.subjectId) : null;
  const reply = await withQuota(profile.id, "tutor", () =>
    AIService.tutorReply(ctx, body.messages, { integrityMode: body.integrityMode, subjectHint: subject?.name }),
  );
  const usage = await getUsageSummary(profile.id);
  return { reply, usage: { used: usage.used, quota: usage.quota, warning: usage.warning } };
});
