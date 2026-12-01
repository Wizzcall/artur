import { z } from "zod";
import { adminRoute, parseBody } from "@/server/api";
import { updateSubject } from "@/server/services/admin";

const schema = z.object({ name: z.string().trim().min(2).max(80).optional(), category: z.string().trim().max(60).optional(), is_active: z.boolean().optional(), color: z.string().regex(/^#[0-9a-fA-F]{6}$/).optional() });

export const PATCH = adminRoute(async (req, { profile }, params) => ({ subject: await updateSubject(profile, z.uuid().parse(params.id), await parseBody(req, schema)) }));
