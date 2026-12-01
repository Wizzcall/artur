import "server-only";
import { serviceDb } from "@/server/db";
import type { TableName } from "@/server/db/types";
import type { Profile, Subscription } from "@/lib/types";
import { deleteAuthUser } from "@/server/auth";
import { cancelStripeSubscriptionNow } from "./billing";

const USER_TABLES: TableName[] = [
  "learning_goals", "study_sessions", "study_plans", "exercise_attempts", "assessment_attempts",
  "usage_events", "user_progress", "reports", "revision_sheets",
];

/** Export RGPD (droit à la portabilité) : toutes les données de l'utilisateur au format JSON. */
export async function exportUserData(profile: Profile) {
  const db = serviceDb();
  const out: Record<string, unknown> = { exported_at: new Date().toISOString(), profile };
  for (const t of USER_TABLES) out[t] = await db.select(t, { filter: { eq: { user_id: profile.id } } });
  out.exercises = await db.select("exercises", { filter: { eq: { user_id: profile.id } } });
  out.assessments = await db.select("assessments", { filter: { eq: { user_id: profile.id } } });
  out.subscription = await db.selectOne("subscriptions", { eq: { user_id: profile.id } });
  return out;
}

/**
 * Suppression définitive du compte et des données (droit à l'effacement).
 * L'abonnement Stripe éventuel est résilié immédiatement. Sur Supabase, la suppression de
 * auth.users entraîne la suppression en cascade de toutes les tables liées.
 */
export async function deleteAccount(profile: Profile) {
  const db = serviceDb();
  const sub = await db.selectOne<Subscription>("subscriptions", { eq: { user_id: profile.id } });
  if (sub?.stripe_subscription_id && sub.status !== "canceled") {
    await cancelStripeSubscriptionNow(sub.stripe_subscription_id);
  }
  // Suppression explicite (indispensable en mode local, redondante mais sûre avec les cascades SQL).
  const exercises = await db.select<{ id: string }>("exercises", { filter: { eq: { user_id: profile.id } } });
  if (exercises.length) await db.delete("exercise_solutions", { in: { exercise_id: exercises.map((e) => e.id) } });
  const assessments = await db.select<{ id: string }>("assessments", { filter: { eq: { user_id: profile.id } } });
  if (assessments.length) await db.delete("assessment_answer_keys", { in: { assessment_id: assessments.map((a) => a.id) } });
  for (const t of USER_TABLES) await db.delete(t, { eq: { user_id: profile.id } });
  await db.delete("exercises", { eq: { user_id: profile.id } });
  await db.delete("assessments", { eq: { user_id: profile.id } });
  await db.delete("subscriptions", { eq: { user_id: profile.id } });
  await db.delete("profiles", { eq: { id: profile.id } });
  await deleteAuthUser(profile.id);
}
