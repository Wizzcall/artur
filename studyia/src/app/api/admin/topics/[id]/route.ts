import { z } from "zod";
import { adminRoute, parseBody } from "@/server/api";
import { deleteTopic, updateTopic } from "@/server/services/admin";

const schema = z.object({
  title: z.string().trim().min(2).max(200).optional(),
  description: z.string().trim().max(2000).nullable().optional(),
  level_id: z.string().max(64).nullable().optional(),
  source: z.string().trim().max(300).nullable().optional(),
  verification_status: z.enum(["unverified", "verified", "needs_review"]).optional(),
});

export const PATCH = adminRoute(async (req, { profile }, params) => ({ topic: await updateTopic(profile, z.uuid().parse(params.id), await parseBody(req, schema)) }));

export const DELETE = adminRoute(async (_req, { profile }, params) => {
  await deleteTopic(profile, z.uuid().parse(params.id));
  return { ok: true };
});
