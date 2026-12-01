import { z } from "zod";
import { parseBody, publicRoute, rateLimit, ApiError } from "@/server/api";
import { AuthError, requestPasswordReset } from "@/server/auth";
import { emailSchema } from "@/lib/validation";

export const POST = publicRoute(async (req) => {
  const ip = req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ?? "local";
  rateLimit(`reset:${ip}`, 5, 10 * 60_000);
  const { email } = await parseBody(req, z.object({ email: emailSchema }));
  try {
    await requestPasswordReset(email);
  } catch (e) {
    if (e instanceof AuthError) throw new ApiError(400, e.code, e.message);
    throw e;
  }
  // Réponse identique que le compte existe ou non (pas d'énumération des e-mails).
  return { ok: true };
});
