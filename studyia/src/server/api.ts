import "server-only";
import { NextResponse } from "next/server";
import { z, ZodError, type ZodType } from "zod";
import { getAuthContext, type AuthContext } from "@/server/auth";
import { env } from "@/lib/env";
import { AIError } from "@/server/ai/providers";

export class ApiError extends Error {
  constructor(public status: number, public code: string, message: string, public details?: unknown) {
    super(message);
  }
}

export const errors = {
  unauthorized: () => new ApiError(401, "UNAUTHORIZED", "Connexion requise."),
  forbidden: (msg = "Accès refusé.") => new ApiError(403, "FORBIDDEN", msg),
  notFound: (msg = "Ressource introuvable.") => new ApiError(404, "NOT_FOUND", msg),
  badRequest: (msg: string, details?: unknown) => new ApiError(400, "BAD_REQUEST", msg, details),
  planRequired: (msg: string) => new ApiError(402, "PLAN_REQUIRED", msg),
  quota: (msg: string) => new ApiError(429, "QUOTA_EXCEEDED", msg),
  rateLimited: () => new ApiError(429, "RATE_LIMITED", "Trop de requêtes. Patiente quelques secondes."),
};

type Handler<C> = (req: Request, ctx: C, params: Record<string, string>) => Promise<unknown>;

function toResponse(e: unknown) {
  if (e instanceof ApiError) {
    return NextResponse.json({ error: { code: e.code, message: e.message, details: e.details } }, { status: e.status });
  }
  if (e instanceof AIError) {
    const status = e.code === "RATE_LIMITED" ? 429 : e.code === "REFUSAL" ? 422 : 503;
    return NextResponse.json({ error: { code: `AI_${e.code}`, message: e.message } }, { status });
  }
  if (e instanceof ZodError) {
    return NextResponse.json(
      { error: { code: "VALIDATION", message: "Données invalides.", details: z.flattenError(e) } },
      { status: 400 },
    );
  }
  console.error("[api] erreur inattendue", e);
  return NextResponse.json(
    { error: { code: "INTERNAL", message: "Une erreur est survenue. Réessaie dans un instant." } },
    { status: 500 },
  );
}

/** Vérifie l'origine des requêtes qui modifient des données (protection CSRF complémentaire à SameSite=Lax). */
function checkOrigin(req: Request) {
  if (req.method === "GET" || req.method === "HEAD") return;
  const origin = req.headers.get("origin");
  if (!origin) return; // clients non navigateur (tests, webhooks signés)
  const host = req.headers.get("x-forwarded-host") ?? req.headers.get("host");
  try {
    if (new URL(origin).host !== host) throw errors.forbidden("Origine de la requête refusée.");
  } catch (e) {
    if (e instanceof ApiError) throw e;
    throw errors.forbidden("Origine de la requête refusée.");
  }
}

type RouteCtx = { params: Promise<Record<string, string>> };

export function userRoute(handler: Handler<AuthContext>) {
  return async (req: Request, route: RouteCtx) => {
    try {
      checkOrigin(req);
      const ctx = await getAuthContext();
      if (!ctx) throw errors.unauthorized();
      const result = await handler(req, ctx, (await route?.params) ?? {});
      return result instanceof Response ? result : NextResponse.json(result ?? { ok: true });
    } catch (e) {
      return toResponse(e);
    }
  };
}

/** Les droits administrateur sont vérifiés ici, côté serveur, à chaque requête. */
export function adminRoute(handler: Handler<AuthContext>) {
  return userRoute(async (req, ctx, params) => {
    if (ctx.profile.role !== "admin") throw errors.forbidden("Réservé aux administrateurs.");
    return handler(req, ctx, params);
  });
}

export function publicRoute(handler: Handler<null>) {
  return async (req: Request, route: RouteCtx) => {
    try {
      checkOrigin(req);
      const result = await handler(req, null, (await route?.params) ?? {});
      return result instanceof Response ? result : NextResponse.json(result ?? { ok: true });
    } catch (e) {
      return toResponse(e);
    }
  };
}

export async function parseBody<T>(req: Request, schema: ZodType<T>): Promise<T> {
  let json: unknown;
  try {
    json = await req.json();
  } catch {
    throw errors.badRequest("Corps de requête JSON invalide.");
  }
  return schema.parse(json);
}

// ---------- Limitation de débit (fenêtre glissante en mémoire, par instance) ----------
// En déploiement multi-instances, la limite réelle reste garantie par le quota mensuel
// atomique en base (consume_ai_quota). Ce limiteur sert de protection anti-rafale.
const buckets = new Map<string, number[]>();

export function rateLimit(key: string, limit = env.aiRateLimitPerMinute, windowMs = 60_000) {
  const now = Date.now();
  const hits = (buckets.get(key) ?? []).filter((t) => now - t < windowMs);
  if (hits.length >= limit) throw errors.rateLimited();
  hits.push(now);
  buckets.set(key, hits);
  if (buckets.size > 50_000) buckets.clear();
}
