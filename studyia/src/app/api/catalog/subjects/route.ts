import { z } from "zod";
import { publicRoute } from "@/server/api";
import { listLevels, listSubjects } from "@/server/services/catalog";

export const GET = publicRoute(async (req) => {
  const cycle = z.enum(["college", "lycee", "universite"]).optional().parse(new URL(req.url).searchParams.get("cycle") ?? undefined);
  const [levels, subjects] = await Promise.all([listLevels(), listSubjects(cycle)]);
  return {
    levels: levels.filter((l) => !cycle || l.cycle === cycle),
    subjects: subjects.map((s) => ({ id: s.id, slug: s.slug, name: s.name, cycle: s.cycle, category: s.category })),
  };
});
