import { parseBody, publicRoute, rateLimit, ApiError } from "@/server/api";
import { AuthError, signIn } from "@/server/auth";
import { signInSchema } from "@/lib/validation";
import { serviceDb } from "@/server/db";
import type { Profile } from "@/lib/types";

export const POST = publicRoute(async (req) => {
  const ip = req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ?? "local";
  rateLimit(`signin:${ip}`, 20, 10 * 60_000);
  const body = await parseBody(req, signInSchema);
  rateLimit(`signin-email:${body.email}`, 10, 10 * 60_000); // anti force brute par compte
  try {
    const user = await signIn(body.email, body.password);
    const profile = await serviceDb().selectOne<Profile>("profiles", { eq: { id: user.id } });
    return { ok: true, redirect: profile?.onboarding_completed ? "/app" : "/onboarding" };
  } catch (e) {
    if (e instanceof AuthError) throw new ApiError(e.code === "ACCOUNT_DISABLED" ? 403 : 401, e.code, e.message);
    throw e;
  }
});
