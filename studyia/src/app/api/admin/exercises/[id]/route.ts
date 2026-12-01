import { z } from "zod";
import { adminRoute, parseBody } from "@/server/api";
import { setExerciseVerification } from "@/server/services/admin";

export const PATCH = adminRoute(async (req, { profile }, params) => {
  const { verification_status } = await parseBody(req, z.object({ verification_status: z.enum(["unverified", "verified", "needs_review"]) }));
  return { exercise: await setExerciseVerification(profile, z.uuid().parse(params.id), verification_status) };
});
