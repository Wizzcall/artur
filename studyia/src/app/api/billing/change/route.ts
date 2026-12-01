import { z } from "zod";
import { parseBody, userRoute } from "@/server/api";
import { changePlan } from "@/server/services/billing";

export const POST = userRoute(async (req, { profile }) => {
  const { planId } = await parseBody(req, z.object({ planId: z.enum(["free", "standard", "expert", "maximum"]) }));
  return { subscription: await changePlan(profile, planId) };
});
