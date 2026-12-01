import { z } from "zod";
import { adminRoute, parseBody } from "@/server/api";
import { deleteUnit, updateUnit } from "@/server/services/admin";

const schema = z.object({ title: z.string().trim().min(2).max(200).optional(), content: z.string().max(20000).nullable().optional(), verification_status: z.enum(["unverified", "verified", "needs_review"]).optional() });

export const PATCH = adminRoute(async (req, { profile }, params) => ({ unit: await updateUnit(profile, z.uuid().parse(params.id), await parseBody(req, schema)) }));

export const DELETE = adminRoute(async (_req, { profile }, params) => {
  await deleteUnit(profile, z.uuid().parse(params.id));
  return { ok: true };
});
