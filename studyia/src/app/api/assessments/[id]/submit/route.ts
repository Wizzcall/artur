import { parseBody, rateLimit, userRoute } from "@/server/api";
import { assessmentSubmitSchema } from "@/lib/validation";
import { submitAttempt } from "@/server/services/assessments";

export const POST = userRoute(async (req, { profile }, params) => {
  rateLimit(`ai:${profile.id}`);
  const { answers } = await parseBody(req, assessmentSubmitSchema);
  const attempt = await submitAttempt(profile, params.id, answers);
  return { attempt: { id: attempt.id, score_20: attempt.score_20 } };
});
