import { z } from "zod";
import { parseBody, userRoute } from "@/server/api";
import { confirmDemoCheckout } from "@/server/services/billing";

export const POST = userRoute(async (req, { profile }) => {
  const { planId } = await parseBody(req, z.object({ planId: z.enum(["standard", "expert", "maximum"]) }));
  return { subscription: await confirmDemoCheckout(profile, planId) };
});
