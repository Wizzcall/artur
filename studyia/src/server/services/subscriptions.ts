import "server-only";
import { serviceDb } from "@/server/db";
import { backendKind } from "@/lib/env";
import { supabaseServiceClient } from "@/server/db/supabase-clients";
import { QUOTA_WARNING_RATIO, USAGE_COST, planHighlights } from "@/lib/plans";
import type { PlanFeatures, PlanId, Subscription, SubscriptionPlan, UsageEvent, UsageKind } from "@/lib/types";
import { errors } from "@/server/api";

export async function listPlans(includeInactive = false): Promise<SubscriptionPlan[]> {
  const plans = await serviceDb().select<SubscriptionPlan>("subscription_plans", {
    filter: includeInactive ? undefined : { eq: { is_active: true } },
    order: [{ column: "sort_order" }],
  });
  return plans.map((p) => ({ ...p, highlights: planHighlights(p) }));
}

export async function getPlan(id: PlanId): Promise<SubscriptionPlan> {
  const p = await serviceDb().selectOne<SubscriptionPlan>("subscription_plans", { eq: { id } });
  if (!p) throw errors.notFound("Formule introuvable.");
  return { ...p, highlights: planHighlights(p) };
}

export async function getSubscription(userId: string): Promise<Subscription | null> {
  return serviceDb().selectOne<Subscription>("subscriptions", { eq: { user_id: userId } });
}

/** Formule réellement applicable : un abonnement résilié ou impayé définitivement retombe sur « Découverte ». */
export function effectivePlanId(sub: Subscription | null): PlanId {
  if (!sub) return "free";
  if (sub.status === "active" || sub.status === "trialing" || sub.status === "past_due") {
    const end = sub.current_period_end ? new Date(sub.current_period_end).getTime() : null;
    if (end !== null && sub.provider === "demo" && sub.cancel_at_period_end && end < Date.now()) return "free";
    // Stripe : renouvellement confirmé par webhook (invoice.paid). Sans confirmation 3 jours après l'échéance : retour au gratuit.
    if (end !== null && sub.provider === "stripe" && end < Date.now() - 3 * 86400_000) return "free";
    return sub.plan_id;
  }
  return "free";
}

export interface Entitlements {
  plan: SubscriptionPlan;
  subscription: Subscription | null;
  features: PlanFeatures;
}

export async function getEntitlements(userId: string): Promise<Entitlements> {
  const subscription = await getSubscription(userId);
  const plan = await getPlan(effectivePlanId(subscription));
  return { plan, subscription, features: plan.features };
}

export function monthStart(d = new Date()): string {
  return new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), 1)).toISOString();
}

export function nextMonthStart(d = new Date()): string {
  return new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth() + 1, 1)).toISOString();
}

export interface UsageSummary {
  used: number;
  quota: number;
  remaining: number;
  ratio: number;
  warning: boolean;
  exhausted: boolean;
  resets_at: string;
  by_kind: Partial<Record<UsageKind, number>>;
}

export async function getUsageSummary(userId: string): Promise<UsageSummary> {
  const { plan } = await getEntitlements(userId);
  const events = await serviceDb().select<UsageEvent>("usage_events", {
    filter: { eq: { user_id: userId }, gte: { created_at: monthStart() } },
  });
  const used = events.reduce((s, e) => s + e.units, 0);
  const by_kind: Partial<Record<UsageKind, number>> = {};
  for (const e of events) by_kind[e.kind] = (by_kind[e.kind] ?? 0) + e.units;
  const quota = plan.monthly_ai_quota;
  const ratio = quota > 0 ? used / quota : 1;
  return {
    used,
    quota,
    remaining: Math.max(0, quota - used),
    ratio,
    warning: ratio >= QUOTA_WARNING_RATIO,
    exhausted: used >= quota,
    resets_at: nextMonthStart(),
    by_kind,
  };
}

export interface QuotaTicket {
  eventId: string;
  units: number;
}

/**
 * Réserve des crédits IA de façon ATOMIQUE avant l'appel au modèle.
 * Sur Supabase : fonction SQL consume_ai_quota (verrou sur la ligne d'abonnement),
 * ce qui reste correct avec plusieurs instances du serveur et des requêtes concurrentes.
 */
export async function consumeQuota(userId: string, kind: UsageKind): Promise<QuotaTicket> {
  const units = USAGE_COST[kind];
  if (backendKind() === "supabase") {
    const { data, error } = await supabaseServiceClient().rpc("consume_ai_quota", {
      p_user_id: userId,
      p_kind: kind,
      p_units: units,
    });
    if (error) {
      if (error.message.includes("QUOTA_EXCEEDED")) throw quotaError();
      throw error;
    }
    return { eventId: String(data), units };
  }
  // Mode local : Node.js exécute ce bloc sans entrelacement (pas d'await entre lecture et écriture).
  const summary = await getUsageSummary(userId);
  if (summary.used + units > summary.quota) throw quotaError();
  const [ev] = await serviceDb().insert<UsageEvent>("usage_events", {
    user_id: userId,
    kind,
    units,
    created_at: new Date().toISOString(),
  });
  return { eventId: ev.id, units };
}

function quotaError() {
  return errors.quota(
    "Tu as utilisé tous tes crédits IA de ce mois-ci. Ils seront renouvelés le 1er du mois prochain, ou tu peux passer à une formule supérieure.",
  );
}

/** Rembourse les crédits si l'appel IA a échoué (l'élève ne paie pas une panne). */
export async function refundQuota(ticket: QuotaTicket) {
  await serviceDb().delete("usage_events", { eq: { id: ticket.eventId } });
}

export async function withQuota<T>(userId: string, kind: UsageKind, fn: () => Promise<T>): Promise<T> {
  const ticket = await consumeQuota(userId, kind);
  try {
    return await fn();
  } catch (e) {
    await refundQuota(ticket).catch(() => undefined);
    throw e;
  }
}

export function requireFeature(features: PlanFeatures, key: keyof PlanFeatures, label: string) {
  if (!features[key]) {
    throw errors.planRequired(`${label} est disponible avec une formule supérieure. Consulte la page Abonnement.`);
  }
}
