import { z } from "zod";
import { adminRoute, parseBody } from "@/server/api";
import { createSubject } from "@/server/services/admin";

const schema = z.object({
  name: z.string().trim().min(2).max(80),
  slug: z.string().trim().regex(/^[a-z0-9-]{2,60}$/),
  cycle: z.enum(["college", "lycee", "universite"]),
  category: z.string().trim().max(60).default(""),
  color: z.string().regex(/^#[0-9a-fA-F]{6}$/).default("#6366f1"),
});

export const POST = adminRoute(async (req, { profile }) => {
  const b = await parseBody(req, schema);
  return { subject: await createSubject(profile, { ...b, sort_order: 100, is_active: true }) };
});
