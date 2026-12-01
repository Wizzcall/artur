import { z } from "zod";
import { adminRoute, parseBody } from "@/server/api";
import { upsertLevel } from "@/server/services/admin";

const schema = z.object({
  id: z.string().trim().regex(/^[a-z0-9-]{1,40}$/, "Identifiant : minuscules, chiffres et tirets."),
  cycle: z.enum(["college", "lycee", "universite"]),
  label: z.string().trim().min(1).max(60),
  sort_order: z.number().int().min(0).max(1000),
  is_active: z.boolean(),
});

export const POST = adminRoute(async (req, { profile }) => ({ level: await upsertLevel(profile, await parseBody(req, schema)) }));
