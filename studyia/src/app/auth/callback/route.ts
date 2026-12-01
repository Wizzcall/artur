import { NextResponse } from "next/server";
import { backendKind, env } from "@/lib/env";
import { supabaseUserClient } from "@/server/db/supabase-clients";
import { ensureProfile } from "@/server/auth";

/** Retour des liens e-mail Supabase (confirmation d'inscription, réinitialisation du mot de passe). */
export async function GET(req: Request) {
  const url = new URL(req.url);
  const code = url.searchParams.get("code");
  const nextParam = url.searchParams.get("next") ?? "/app";
  const next = nextParam.startsWith("/") && !nextParam.startsWith("//") ? nextParam : "/app";
  if (backendKind() === "supabase" && code) {
    const supabase = await supabaseUserClient();
    const { data, error } = await supabase.auth.exchangeCodeForSession(code);
    if (!error && data.user) {
      await ensureProfile({ id: data.user.id, email: data.user.email ?? "" });
      return NextResponse.redirect(new URL(next, env.appUrl));
    }
  }
  return NextResponse.redirect(new URL("/connexion?error=lien", env.appUrl));
}
