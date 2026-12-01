import { z } from "zod";
import { adminRoute, parseBody } from "@/server/api";
import { createTopic } from "@/server/services/admin";

const schema = z.object({
  subject_id: z.uuid(),
  level_id: z.string().max(64).nullable(),
  parent_id: z.uuid().nullable().default(null),
  title: z.string().trim().min(2).max(200),
  description: z.string().trim().max(2000).nullable().default(null),
  source: z.string().trim().max(300).nullable().default(null),
});

export const POST = adminRoute(async (req, { profile }) => ({ topic: await createTopic(profile, await parseBody(req, schema)) }));
