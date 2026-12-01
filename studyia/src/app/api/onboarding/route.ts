import { parseBody, userRoute } from "@/server/api";
import { onboardingSchema } from "@/lib/validation";
import { completeOnboarding } from "@/server/services/onboarding";

export const POST = userRoute(async (req, { profile }) => {
  const input = await parseBody(req, onboardingSchema);
  const plan = await completeOnboarding(profile, input);
  return { ok: true, plan };
});
