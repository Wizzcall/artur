import { z } from "zod";
import { adminRoute, parseBody } from "@/server/api";
import { resolveReport } from "@/server/services/admin";

export const PATCH = adminRoute(async (req, { profile }, params) => {
  const b = await parseBody(req, z.object({ status: z.enum(["open", "resolved", "dismissed"]), note: z.string().trim().max(1000).nullable().default(null) }));
  return { report: await resolveReport(profile, z.uuid().parse(params.id), b.status, b.note) };
});
