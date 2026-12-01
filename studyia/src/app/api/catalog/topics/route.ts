import { z } from "zod";
import { publicRoute } from "@/server/api";
import { listTopicsForSubjects } from "@/server/services/catalog";

const query = z.object({
  subjectIds: z.string().max(2000).transform((s) => s.split(",").filter(Boolean)).pipe(z.array(z.uuid()).max(20)),
  levelId: z.string().max(64).optional(),
});

export const GET = publicRoute(async (req) => {
  const url = new URL(req.url);
  const q = query.parse({ subjectIds: url.searchParams.get("subjectIds") ?? "", levelId: url.searchParams.get("levelId") ?? undefined });
  const topics = await listTopicsForSubjects(q.subjectIds, q.levelId);
  return { topics: topics.map((t) => ({ id: t.id, subject_id: t.subject_id, title: t.title, level_id: t.level_id, verification_status: t.verification_status })) };
});
