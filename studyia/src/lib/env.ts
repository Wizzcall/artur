import "server-only";

/**
 * Configuration serveur centralisée. Toutes les clés secrètes sont lues ici,
 * côté serveur uniquement (le module "server-only" empêche tout import client).
 */

function bool(v: string | undefined, def = false) {
  if (v === undefined || v === "") return def;
  return ["1", "true", "yes", "on"].includes(v.toLowerCase());
}

export const env = {
  appUrl: process.env.NEXT_PUBLIC_APP_URL || "http://localhost:3000",
  isProduction: process.env.NODE_ENV === "production",

  // Supabase
  supabaseUrl: process.env.NEXT_PUBLIC_SUPABASE_URL || "",
  supabaseAnonKey: process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY || "",
  supabaseServiceRoleKey: process.env.SUPABASE_SERVICE_ROLE_KEY || "",

  // Stockage local (développement / démonstration uniquement)
  sessionSecret: process.env.SESSION_SECRET || "",
  localDataFile: process.env.LOCAL_DATA_FILE || ".data/studyia-local.json",
  allowLocalBackendInProduction: bool(process.env.ALLOW_LOCAL_BACKEND_IN_PRODUCTION),

  // IA
  aiProvider: (process.env.AI_PROVIDER || "").toLowerCase(), // anthropic | openai-compatible | mock
  aiModel: process.env.AI_MODEL || "",
  aiApiKey: process.env.AI_API_KEY || process.env.ANTHROPIC_API_KEY || "",
  aiBaseUrl: process.env.AI_BASE_URL || "",
  aiTimeoutMs: Number(process.env.AI_TIMEOUT_MS || 60000),

  // Stripe
  stripeSecretKey: process.env.STRIPE_SECRET_KEY || "",
  stripeWebhookSecret: process.env.STRIPE_WEBHOOK_SECRET || "",
  stripeLiveModeConfirmed: bool(process.env.STRIPE_LIVE_MODE_CONFIRMED),
  allowDemoBilling: bool(process.env.ALLOW_DEMO_BILLING, process.env.NODE_ENV !== "production"),

  // Administration
  adminEmails: (process.env.ADMIN_EMAILS || "")
    .split(",")
    .map((s) => s.trim().toLowerCase())
    .filter(Boolean),

  // Limites anti-abus (par utilisateur et par minute, par instance)
  aiRateLimitPerMinute: Number(process.env.AI_RATE_LIMIT_PER_MINUTE || 20),
};

export const isSupabaseConfigured = () =>
  Boolean(env.supabaseUrl && env.supabaseAnonKey && env.supabaseServiceRoleKey);

export type BackendKind = "supabase" | "local";

export function backendKind(): BackendKind {
  if (isSupabaseConfigured()) return "supabase";
  if (env.isProduction && !env.allowLocalBackendInProduction && process.env.NEXT_PHASE !== "phase-production-build") {
    throw new Error(
      "Supabase n'est pas configuré. Le stockage local n'est pas autorisé en production " +
        "(définir NEXT_PUBLIC_SUPABASE_URL, NEXT_PUBLIC_SUPABASE_ANON_KEY et SUPABASE_SERVICE_ROLE_KEY).",
    );
  }
  return "local";
}

export type StripeMode = "live" | "test" | "demo" | "disabled";

export function stripeMode(): StripeMode {
  const k = env.stripeSecretKey;
  if (k.startsWith("sk_live_")) return env.stripeLiveModeConfirmed ? "live" : "disabled";
  if (k.startsWith("sk_test_")) return "test";
  return env.allowDemoBilling ? "demo" : "disabled";
}
