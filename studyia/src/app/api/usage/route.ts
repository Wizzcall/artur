import { userRoute } from "@/server/api";
import { getEntitlements, getUsageSummary } from "@/server/services/subscriptions";

export const GET = userRoute(async (_req, { profile }) => {
  const [usage, ent] = await Promise.all([getUsageSummary(profile.id), getEntitlements(profile.id)]);
  return { usage, plan: { id: ent.plan.id, name: ent.plan.name, features: ent.features }, subscription: ent.subscription };
});
