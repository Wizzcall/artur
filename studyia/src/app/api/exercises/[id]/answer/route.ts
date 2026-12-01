import { z } from "zod";
import { parseBody, rateLimit, userRoute } from "@/server/api";
import { submitAnswer } from "@/server/services/exercises";

export const POST = userRoute(async (req, { profile }, params) => {
  rateLimit(`answer:${profile.id}`, 60);
  const body = await parseBody(req, z.object({ answer: z.string().max(6000), hintsUsed: z.number().int().min(0).max(5).default(0) }));
  return submitAnswer(profile, params.id, body.answer, body.hintsUsed);
});
