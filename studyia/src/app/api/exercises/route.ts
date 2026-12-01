import { parseBody, rateLimit, userRoute } from "@/server/api";
import { exerciseRequestSchema } from "@/lib/validation";
import { generateExercises, listExercises } from "@/server/services/exercises";

export const GET = userRoute(async (req, { profile }) => {
  const subjectId = new URL(req.url).searchParams.get("subjectId") ?? undefined;
  return { exercises: await listExercises(profile.id, { subjectId }) };
});

export const POST = userRoute(async (req, { profile }) => {
  rateLimit(`ai:${profile.id}`);
  const body = await parseBody(req, exerciseRequestSchema);
  return { exercises: await generateExercises(profile, body) };
});
