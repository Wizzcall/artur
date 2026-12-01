import { rateLimit, userRoute } from "@/server/api";
import { addAiObjectives } from "@/server/services/study-plan";

export const POST = userRoute(async (_req, { profile }) => {
  rateLimit(`ai:${profile.id}`);
  return addAiObjectives(profile);
});
