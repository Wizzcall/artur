import { parseBody, userRoute } from "@/server/api";
import { sessionPatchSchema } from "@/lib/validation";
import { deleteSession, updateSession } from "@/server/services/study-plan";

export const PATCH = userRoute(async (req, { profile }, params) => updateSession(profile.id, params.id, await parseBody(req, sessionPatchSchema)));

export const DELETE = userRoute(async (_req, { profile }, params) => {
  await deleteSession(profile.id, params.id);
  return { ok: true };
});
