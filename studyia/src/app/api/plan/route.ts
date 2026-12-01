import { z } from "zod";
import { parseBody, userRoute } from "@/server/api";
import { generatePlan, getActivePlan } from "@/server/services/study-plan";

export const GET = userRoute(async (_req, { profile }) => getActivePlan(profile.id));

export const POST = userRoute(async (req, { profile }) => {
  const { mode } = await parseBody(req, z.object({ mode: z.enum(["initial", "adaptive"]).default("initial") }));
  return generatePlan(profile, mode);
});
