import { parseBody, publicRoute, rateLimit, ApiError } from "@/server/api";
import { AuthError, signUp } from "@/server/auth";
import { signUpSchema } from "@/lib/validation";

export const POST = publicRoute(async (req) => {
  const ip = req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ?? "local";
  rateLimit(`signup:${ip}`, 10, 10 * 60_000);
  const body = await parseBody(req, signUpSchema);
  try {
    const res = await signUp(body.email, body.password);
    return { ok: true, needsEmailConfirmation: res.needsEmailConfirmation };
  } catch (e) {
    if (e instanceof AuthError) throw new ApiError(e.code === "EMAIL_TAKEN" ? 409 : 400, e.code, e.message);
    throw e;
  }
});
