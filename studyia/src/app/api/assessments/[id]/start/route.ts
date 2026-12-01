import { userRoute } from "@/server/api";
import { startAttempt } from "@/server/services/assessments";

export const POST = userRoute(async (_req, { profile }, params) => {
  const attempt = await startAttempt(profile.id, params.id);
  return { attempt: { id: attempt.id, started_at: attempt.started_at, status: attempt.status } };
});
