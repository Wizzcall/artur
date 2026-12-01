import "server-only";
import { cache } from "react";
import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { backendKind, env } from "@/lib/env";
import { supabaseServiceClient, supabaseUserClient } from "@/server/db/supabase-clients";
import { serviceDb } from "@/server/db";
import type { Profile, Subscription } from "@/lib/types";
import {
  LOCAL_SESSION_COOKIE,
  localDeleteUser,
  localSignIn,
  localSignUp,
  sessionCookieOptions,
  signSession,
  verifySession,
} from "./local-auth";

export interface SessionUser {
  id: string;
  email: string;
}

export class AuthError extends Error {
  constructor(public code: string, message: string) {
    super(message);
  }
}

/** Utilisateur authentifié de la requête courante (vérifié côté serveur). */
export const getSessionUser = cache(async (): Promise<SessionUser | null> => {
  if (backendKind() === "supabase") {
    const supabase = await supabaseUserClient();
    // getUser() revalide le jeton auprès de Supabase Auth (contrairement à getSession()).
    const { data } = await supabase.auth.getUser();
    if (!data.user) return null;
    return { id: data.user.id, email: data.user.email ?? "" };
  }
  const store = await cookies();
  const uid = verifySession(store.get(LOCAL_SESSION_COOKIE)?.value);
  if (!uid) return null;
  const profile = await serviceDb().selectOne<Profile>("profiles", { eq: { id: uid } });
  return { id: uid, email: profile?.email ?? "" };
});

/**
 * Crée (si besoin) le profil et l'abonnement gratuit, et applique ADMIN_EMAILS.
 * Sur Supabase, le trigger SQL handle_new_user fait déjà ce travail : cette fonction est idempotente.
 */
export async function ensureProfile(user: SessionUser): Promise<Profile> {
  const db = serviceDb();
  let profile = await db.selectOne<Profile>("profiles", { eq: { id: user.id } });
  const now = new Date().toISOString();
  if (!profile) {
    [profile] = await db.insert<Profile>("profiles", {
      id: user.id,
      email: user.email,
      display_name: null,
      role: "student",
      cycle: null,
      level_id: null,
      current_average: null,
      target_average: null,
      daily_minutes: null,
      study_days: [1, 2, 3, 4, 5, 6],
      onboarding_completed: false,
      is_disabled: false,
      created_at: now,
      updated_at: now,
    });
  }
  const sub = await db.selectOne<Subscription>("subscriptions", { eq: { user_id: user.id } });
  if (!sub) {
    await db.insert<Subscription>("subscriptions", {
      user_id: user.id,
      plan_id: "free",
      status: "active",
      provider: "free",
      stripe_customer_id: null,
      stripe_subscription_id: null,
      current_period_start: now,
      current_period_end: null,
      cancel_at_period_end: false,
      created_at: now,
      updated_at: now,
    });
  }
  if (user.email && env.adminEmails.includes(user.email.toLowerCase()) && profile.role !== "admin") {
    [profile] = await db.update<Profile>("profiles", { eq: { id: user.id } }, { role: "admin", updated_at: now });
  }
  return profile;
}

export async function signUp(email: string, password: string): Promise<{ user: SessionUser | null; needsEmailConfirmation: boolean }> {
  if (backendKind() === "supabase") {
    const supabase = await supabaseUserClient();
    const { data, error } = await supabase.auth.signUp({
      email,
      password,
      options: { emailRedirectTo: `${env.appUrl}/auth/callback?next=/onboarding` },
    });
    if (error) throw new AuthError("SIGNUP_FAILED", traduireErreurSupabase(error.message));
    if (!data.user) throw new AuthError("SIGNUP_FAILED", "Inscription impossible.");
    // Supabase renvoie un utilisateur sans identités si l'e-mail existe déjà (anti-énumération).
    if (data.user.identities && data.user.identities.length === 0) {
      return { user: null, needsEmailConfirmation: true };
    }
    const user = { id: data.user.id, email: data.user.email ?? email };
    await ensureProfile(user);
    return { user: data.session ? user : null, needsEmailConfirmation: !data.session };
  }
  try {
    const user = localSignUp(email, password);
    await ensureProfile(user);
    await setLocalSession(user.id);
    return { user, needsEmailConfirmation: false };
  } catch (e) {
    if (e instanceof Error && e.message === "EMAIL_TAKEN") {
      throw new AuthError("EMAIL_TAKEN", "Un compte existe déjà avec cette adresse e-mail.");
    }
    throw e;
  }
}

export async function signIn(email: string, password: string): Promise<SessionUser> {
  let user: SessionUser | null = null;
  if (backendKind() === "supabase") {
    const supabase = await supabaseUserClient();
    const { data, error } = await supabase.auth.signInWithPassword({ email, password });
    if (error || !data.user) throw new AuthError("INVALID_CREDENTIALS", error ? traduireErreurSupabase(error.message) : "Identifiants invalides.");
    user = { id: data.user.id, email: data.user.email ?? email };
  } else {
    user = localSignIn(email, password);
    if (!user) throw new AuthError("INVALID_CREDENTIALS", "Adresse e-mail ou mot de passe incorrect.");
  }
  const profile = await ensureProfile(user);
  if (profile.is_disabled) {
    await signOut();
    throw new AuthError("ACCOUNT_DISABLED", "Ce compte a été désactivé. Contacte le support.");
  }
  if (backendKind() === "local") await setLocalSession(user.id);
  return user;
}

async function setLocalSession(userId: string) {
  const store = await cookies();
  store.set(LOCAL_SESSION_COOKIE, signSession(userId), sessionCookieOptions);
}

export async function signOut() {
  if (backendKind() === "supabase") {
    const supabase = await supabaseUserClient();
    await supabase.auth.signOut();
    return;
  }
  const store = await cookies();
  store.delete(LOCAL_SESSION_COOKIE);
}

export async function requestPasswordReset(email: string) {
  if (backendKind() !== "supabase") {
    throw new AuthError("UNAVAILABLE", "La réinitialisation par e-mail nécessite Supabase (non configuré en mode local).");
  }
  const supabase = await supabaseUserClient();
  await supabase.auth.resetPasswordForEmail(email, { redirectTo: `${env.appUrl}/auth/callback?next=/app/compte` });
}

export async function updatePassword(password: string) {
  if (backendKind() !== "supabase") throw new AuthError("UNAVAILABLE", "Indisponible en mode local.");
  const supabase = await supabaseUserClient();
  const { error } = await supabase.auth.updateUser({ password });
  if (error) throw new AuthError("UPDATE_FAILED", traduireErreurSupabase(error.message));
}

/** Supprime définitivement l'identité d'authentification (les données suivent par ON DELETE CASCADE). */
export async function deleteAuthUser(userId: string) {
  if (backendKind() === "supabase") {
    const { error } = await supabaseServiceClient().auth.admin.deleteUser(userId);
    if (error) throw new AuthError("DELETE_FAILED", error.message);
    return;
  }
  localDeleteUser(userId);
}

function traduireErreurSupabase(msg: string): string {
  const m = msg.toLowerCase();
  if (m.includes("invalid login")) return "Adresse e-mail ou mot de passe incorrect.";
  if (m.includes("email not confirmed")) return "Confirme d'abord ton adresse e-mail (lien reçu par e-mail).";
  if (m.includes("already registered")) return "Un compte existe déjà avec cette adresse e-mail.";
  if (m.includes("password")) return "Mot de passe refusé : utilise au moins 8 caractères avec lettres et chiffres.";
  if (m.includes("rate limit")) return "Trop de tentatives. Réessaie dans quelques minutes.";
  return msg;
}

// ---------- Garde-fous utilisés par les pages et les routes API ----------

export interface AuthContext {
  user: SessionUser;
  profile: Profile;
}

export async function getAuthContext(): Promise<AuthContext | null> {
  const user = await getSessionUser();
  if (!user) return null;
  const profile = await ensureProfile(user);
  if (profile.is_disabled) return null;
  return { user, profile };
}

/** Pour les pages : redirige vers la connexion si besoin. */
export async function requirePageUser(opts: { onboarded?: boolean } = {}): Promise<AuthContext> {
  const ctx = await getAuthContext();
  if (!ctx) redirect("/connexion");
  if (opts.onboarded !== false && !ctx.profile.onboarding_completed) redirect("/onboarding");
  return ctx;
}

export async function requirePageAdmin(): Promise<AuthContext> {
  const ctx = await getAuthContext();
  if (!ctx) redirect("/connexion?next=/admin");
  if (ctx.profile.role !== "admin") redirect("/app");
  return ctx;
}
