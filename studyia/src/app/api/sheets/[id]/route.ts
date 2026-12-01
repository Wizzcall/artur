import { userRoute } from "@/server/api";
import { deleteRevisionSheet } from "@/server/services/misc";

export const DELETE = userRoute(async (_req, { profile }, params) => {
  await deleteRevisionSheet(profile.id, params.id);
  return { ok: true };
});
