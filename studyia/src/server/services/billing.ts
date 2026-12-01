import "server-only";
import Stripe from "stripe";
import { env, stripeMode } from "@/lib/env";
import { serviceDb } from "@/server/db";
import type { PlanId, Profile, Subscription, SubscriptionPlan, SubscriptionStatus } from "@/lib/types";
import { errors } from "@/server/api";
import { getPlan, getSubscription } from "./subscriptions";
import { audit } from "./admin";

/**
 * Paiements.
 *  - mode "test" / "live" : Stripe Checkout + Billing Portal + webhooks signés.
 *    L'abonnement n'est JAMAIS activé sur simple retour du navigateur : uniquement après réception
 *    et vérification de signature d'un événement Stripe (webhook).
 *  - mode "demo" : paiement simulé, aucune transaction réelle (développement / démonstration).
 *  - mode "disabled" : clé live présente sans STRIPE_LIVE_MODE_CONFIRMED=true, ou démo interdite.
 */

let client: Stripe | null = null;
function stripe(): Stripe {
  const mode = stripeMode();
  if (mode !== "test" && mode !== "live") throw errors.badRequest("Les paiements Stripe ne sont pas activés sur cette instance.");
  if (!client) client = new Stripe(env.stripeSecretKey, { maxNetworkRetries: 2, timeout: 20_000 });
  return client;
}

export function billingInfo() {
  return { mode: stripeMode() };
}

const isPaidActive = (s: Subscription | null) => !!s && s.plan_id !== "free" && ["active", "trialing", "past_due"].includes(s.status);

async function saveSubscription(userId: string, patch: Partial<Subscription>) {
  const db = serviceDb();
  const now = new Date().toISOString();
  const existing = await db.selectOne<Subscription>("subscriptions", { eq: { user_id: userId } });
  if (existing) return (await db.update<Subscription>("subscriptions", { eq: { user_id: userId } }, { ...patch, updated_at: now }))[0];
  return (await db.insert<Subscription>("subscriptions", { user_id: userId, plan_id: "free", status: "active", provider: "free", cancel_at_period_end: false, ...patch, created_at: now, updated_at: now }))[0];
}

function addMonth(d: Date) {
  const x = new Date(d);
  x.setMonth(x.getMonth() + 1);
  return x;
}

// ---------- Souscription ----------

export async function startCheckout(profile: Profile, planId: PlanId): Promise<{ url: string }> {
  const plan = await getPlan(planId);
  if (!plan.is_active || plan.price_cents <= 0) throw errors.badRequest("Cette formule ne peut pas être souscrite.");
  const current = await getSubscription(profile.id);
  if (isPaidActive(current)) throw errors.badRequest("Tu as déjà un abonnement actif : utilise « Changer de formule ».");

  const mode = stripeMode();
  if (mode === "demo") return { url: `/app/abonnement/paiement-demo?plan=${plan.id}` };
  if (mode === "disabled") throw errors.badRequest("Les paiements ne sont pas encore ouverts sur STUDYIA.");
  if (!plan.stripe_price_id) throw errors.badRequest("Cette formule n'est pas encore reliée à un tarif Stripe (configuration administrateur).");

  const s = stripe();
  let customerId = current?.stripe_customer_id ?? null;
  if (!customerId) {
    // L'e-mail est transmis à Stripe uniquement pour la facturation et les reçus.
    const customer = await s.customers.create({ email: profile.email ?? undefined, metadata: { user_id: profile.id } });
    customerId = customer.id;
    await saveSubscription(profile.id, { stripe_customer_id: customerId });
  }
  const session = await s.checkout.sessions.create({
    mode: "subscription",
    customer: customerId,
    client_reference_id: profile.id,
    line_items: [{ price: plan.stripe_price_id, quantity: 1 }],
    subscription_data: { metadata: { user_id: profile.id, plan_id: plan.id } },
    metadata: { user_id: profile.id, plan_id: plan.id },
    allow_promotion_codes: false,
    locale: "fr",
    success_url: `${env.appUrl}/app/abonnement?checkout=success`,
    cancel_url: `${env.appUrl}/app/abonnement?checkout=cancel`,
  });
  if (!session.url) throw errors.badRequest("Impossible de créer la session de paiement.");
  return { url: session.url };
}

/** Paiement simulé (mode démonstration uniquement — refusé dès que Stripe est configuré). */
export async function confirmDemoCheckout(profile: Profile, planId: PlanId) {
  if (stripeMode() !== "demo") throw errors.forbidden("Le paiement de démonstration est désactivé.");
  const plan = await getPlan(planId);
  if (plan.price_cents <= 0 || !plan.is_active) throw errors.badRequest("Formule invalide.");
  const now = new Date();
  const sub = await saveSubscription(profile.id, {
    plan_id: plan.id, status: "active", provider: "demo", current_period_start: now.toISOString(),
    current_period_end: addMonth(now).toISOString(), cancel_at_period_end: false,
  });
  await audit(profile.id, "billing.demo_checkout", profile.id, { plan: plan.id });
  return sub;
}

export async function changePlan(profile: Profile, planId: PlanId) {
  const current = await getSubscription(profile.id);
  if (!isPaidActive(current)) throw errors.badRequest("Aucun abonnement payant actif : souscris d'abord une formule.");
  if (planId === current!.plan_id) throw errors.badRequest("C'est déjà ta formule actuelle.");
  if (planId === "free") return cancelSubscription(profile);
  const plan = await getPlan(planId);
  if (!plan.is_active || plan.price_cents <= 0) throw errors.badRequest("Formule indisponible.");

  if (current!.provider === "demo") {
    return saveSubscription(profile.id, { plan_id: plan.id, cancel_at_period_end: false });
  }
  if (!plan.stripe_price_id || !current!.stripe_subscription_id) throw errors.badRequest("Formule non reliée à Stripe.");
  const s = stripe();
  const stripeSub = await s.subscriptions.retrieve(current!.stripe_subscription_id);
  const item = stripeSub.items.data[0];
  await s.subscriptions.update(current!.stripe_subscription_id, {
    items: [{ id: item.id, price: plan.stripe_price_id }],
    proration_behavior: "create_prorations",
    cancel_at_period_end: false,
    metadata: { user_id: profile.id, plan_id: plan.id },
  });
  // L'état local sera mis à jour par le webhook customer.subscription.updated (source de vérité).
  return current;
}

export async function cancelSubscription(profile: Profile) {
  const current = await getSubscription(profile.id);
  if (!isPaidActive(current)) throw errors.badRequest("Aucun abonnement payant à résilier.");
  if (current!.provider === "stripe" && current!.stripe_subscription_id) {
    await stripe().subscriptions.update(current!.stripe_subscription_id, { cancel_at_period_end: true });
  }
  // Effet immédiat sur l'affichage ; l'accès reste ouvert jusqu'à la fin de la période payée.
  return saveSubscription(profile.id, { cancel_at_period_end: true });
}

export async function resumeSubscription(profile: Profile) {
  const current = await getSubscription(profile.id);
  if (!isPaidActive(current) || !current!.cancel_at_period_end) throw errors.badRequest("Rien à réactiver.");
  if (current!.provider === "stripe" && current!.stripe_subscription_id) {
    await stripe().subscriptions.update(current!.stripe_subscription_id, { cancel_at_period_end: false });
  }
  return saveSubscription(profile.id, { cancel_at_period_end: false });
}

export async function createPortalSession(profile: Profile): Promise<{ url: string }> {
  const current = await getSubscription(profile.id);
  if (!current?.stripe_customer_id) throw errors.badRequest("Aucun compte de facturation Stripe associé.");
  const session = await stripe().billingPortal.sessions.create({ customer: current.stripe_customer_id, return_url: `${env.appUrl}/app/abonnement`, locale: "fr" });
  return { url: session.url };
}

export async function cancelStripeSubscriptionNow(stripeSubscriptionId: string) {
  const mode = stripeMode();
  if (mode !== "test" && mode !== "live") return;
  try {
    await stripe().subscriptions.cancel(stripeSubscriptionId);
  } catch (e) {
    console.error("[billing] résiliation Stripe impossible lors de la suppression du compte", e);
    throw errors.badRequest("Impossible de résilier l'abonnement Stripe. Réessaie ou contacte le support.");
  }
}

// ---------- Webhooks ----------

function mapStatus(s: Stripe.Subscription.Status): SubscriptionStatus {
  switch (s) {
    case "active": return "active";
    case "trialing": return "trialing";
    case "past_due": return "past_due";
    case "incomplete": return "incomplete";
    default: return "canceled"; // canceled, unpaid, incomplete_expired, paused
  }
}

async function planFromPrice(priceId: string | undefined): Promise<PlanId | null> {
  if (!priceId) return null;
  const p = await serviceDb().selectOne<SubscriptionPlan>("subscription_plans", { eq: { stripe_price_id: priceId } });
  return p?.id ?? null;
}

async function userIdFor(sub: Stripe.Subscription): Promise<string | null> {
  if (sub.metadata?.user_id) return sub.metadata.user_id;
  const customer = typeof sub.customer === "string" ? sub.customer : sub.customer.id;
  const row = await serviceDb().selectOne<Subscription>("subscriptions", { eq: { stripe_customer_id: customer } });
  return row?.user_id ?? null;
}

export async function syncStripeSubscription(sub: Stripe.Subscription) {
  const userId = await userIdFor(sub);
  if (!userId) {
    console.error("[billing] abonnement Stripe sans utilisateur associé", sub.id);
    return;
  }
  const item = sub.items.data[0];
  const planId = await planFromPrice(item?.price?.id);
  if (!planId) {
    console.error("[billing] prix Stripe inconnu (à relier dans l'administration)", item?.price?.id);
    return;
  }
  // Depuis l'API Stripe 2025-03, les périodes sont portées par les items d'abonnement.
  const raw = sub as unknown as { current_period_start?: number; current_period_end?: number };
  const itemRaw = item as unknown as { current_period_start?: number; current_period_end?: number };
  const start = itemRaw.current_period_start ?? raw.current_period_start;
  const end = itemRaw.current_period_end ?? raw.current_period_end;
  const status = mapStatus(sub.status);
  await saveSubscription(userId, {
    plan_id: status === "canceled" ? "free" : planId,
    status: status === "canceled" ? "active" : status,
    provider: status === "canceled" ? "free" : "stripe",
    stripe_customer_id: typeof sub.customer === "string" ? sub.customer : sub.customer.id,
    stripe_subscription_id: status === "canceled" ? null : sub.id,
    current_period_start: start ? new Date(start * 1000).toISOString() : null,
    current_period_end: status === "canceled" ? null : end ? new Date(end * 1000).toISOString() : null,
    cancel_at_period_end: status === "canceled" ? false : Boolean(sub.cancel_at_period_end),
  });
}

/** Vérifie la signature, garantit l'idempotence et applique l'événement. */
export async function handleStripeWebhook(rawBody: string, signature: string | null) {
  if (!env.stripeWebhookSecret) throw errors.badRequest("STRIPE_WEBHOOK_SECRET non configuré.");
  if (!signature) throw errors.badRequest("Signature Stripe manquante.");
  let event: Stripe.Event;
  try {
    event = stripe().webhooks.constructEvent(rawBody, signature, env.stripeWebhookSecret);
  } catch {
    throw errors.badRequest("Signature Stripe invalide.");
  }
  const db = serviceDb();
  if (await db.selectOne("stripe_events", { eq: { id: event.id } })) return { received: true, duplicate: true };

  const s = stripe();
  switch (event.type) {
    case "checkout.session.completed": {
      const session = event.data.object as Stripe.Checkout.Session;
      if (session.mode === "subscription" && session.subscription) {
        const id = typeof session.subscription === "string" ? session.subscription : session.subscription.id;
        await syncStripeSubscription(await s.subscriptions.retrieve(id));
      }
      break;
    }
    case "customer.subscription.created":
    case "customer.subscription.updated":
    case "customer.subscription.deleted":
      await syncStripeSubscription(event.data.object as Stripe.Subscription);
      break;
    case "invoice.paid":
    case "invoice.payment_failed": {
      const invoice = event.data.object as unknown as { subscription?: string | { id: string }; parent?: { subscription_details?: { subscription?: string } } };
      const subId = invoice.parent?.subscription_details?.subscription ?? (typeof invoice.subscription === "string" ? invoice.subscription : invoice.subscription?.id);
      if (subId) await syncStripeSubscription(await s.subscriptions.retrieve(subId)); // renouvellement ou impayé
      break;
    }
    default:
      break;
  }
  await db.insert("stripe_events", { id: event.id, type: event.type, processed_at: new Date().toISOString() });
  return { received: true };
}
