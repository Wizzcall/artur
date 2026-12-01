import { userRoute } from "@/server/api";
import { resumeSubscription } from "@/server/services/billing";

export const POST = userRoute(async (_req, { profile }) => ({ subscription: await resumeSubscription(profile) }));
