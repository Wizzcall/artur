import { userRoute } from "@/server/api";
import { cancelSubscription } from "@/server/services/billing";

export const POST = userRoute(async (_req, { profile }) => ({ subscription: await cancelSubscription(profile) }));
