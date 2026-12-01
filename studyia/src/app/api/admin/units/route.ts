import { z } from "zod";
import { adminRoute, parseBody } from "@/server/api";
import { createUnit } from "@/server/services/admin";

const schema = z.object({ topic_id: z.uuid(), kind: z.enum(["subchapter", "lesson", "skill"]), title: z.string().trim().min(2).max(200), content: z.string().max(20000).nullable().default(null) });

export const POST = adminRoute(async (req, { profile }) => ({ unit: await createUnit(profile, await parseBody(req, schema)) }));
