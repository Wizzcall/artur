import { parseBody, userRoute } from "@/server/api";
import { reportSchema } from "@/lib/validation";
import { createReport } from "@/server/services/misc";

export const POST = userRoute(async (req, { profile }) => {
  const body = await parseBody(req, reportSchema);
  await createReport(profile.id, body);
  return { ok: true };
});
