import { z } from "zod";
import { parseBody, userRoute } from "@/server/api";
import { revealHint } from "@/server/services/exercises";

export const POST = userRoute(async (req, { profile }, params) => {
  const { index } = await parseBody(req, z.object({ index: z.number().int().min(0).max(5) }));
  return revealHint(profile.id, params.id, index);
});
