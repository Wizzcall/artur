import { userRoute } from "@/server/api";
import { createPortalSession } from "@/server/services/billing";

export const POST = userRoute(async (_req, { profile }) => createPortalSession(profile));
