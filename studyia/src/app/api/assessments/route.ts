import { parseBody, rateLimit, userRoute } from "@/server/api";
import { assessmentRequestSchema } from "@/lib/validation";
import { generateAssessment, listAssessments } from "@/server/services/assessments";

export const GET = userRoute(async (_req, { profile }) => ({ assessments: await listAssessments(profile.id) }));

export const POST = userRoute(async (req, { profile }) => {
  rateLimit(`ai:${profile.id}`);
  const assessment = await generateAssessment(profile, await parseBody(req, assessmentRequestSchema));
  return { assessment: { id: assessment.id } };
});
