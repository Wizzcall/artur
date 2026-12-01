import type { Metadata } from "next";
import { CreditCard } from "lucide-react";
import { requirePageUser } from "@/server/auth";
import { getEntitlements, getUsageSummary, listPlans } from "@/server/services/subscriptions";
import { billingInfo } from "@/server/services/billing";
import { Alert, Badge, Card, CardTitle, PageHeader, Progress } from "@/components/ui";
import { USAGE_LABEL, formatPrice } from "@/lib/plans";
import type { UsageKind } from "@/lib/types";
import { PlanActions } from "./plan-actions";

export const metadata: Metadata = { title: "Abonnement" };

export default async function SubscriptionPage({ searchParams }: { searchParams: Promise<{ checkout?: string }> }) {
  const { profile } = await requirePageUser();
  const { checkout } = await searchParams;
  const [ent, usage, plans] = await Promise.all([getEntitlements(profile.id), getUsageSummary(profile.id), listPlans()]);
  const billing = billingInfo();
  const sub = ent.subscription;
  const pct = Math.min(100, usage.ratio * 100);
  return (
    <>
      <PageHeader title="Abonnement et crédits IA" />
      {checkout === "success" && <Alert tone="success" className="mb-4">Paiement reçu ! Ton abonnement est activé dès que Stripe nous confirme le paiement (quelques secondes). Actualise la page si besoin.</Alert>}
      {checkout === "cancel" && <Alert tone="warning" className="mb-4">Paiement annulé : aucun montant n&apos;a été débité.</Alert>}
      {billing.mode === "demo" && <Alert tone="info" className="mb-4"><b>Paiements en mode démonstration</b> : Stripe n&apos;est pas configuré, aucun paiement réel n&apos;est possible. Les souscriptions sont simulées pour tester l&apos;application.</Alert>}
      {billing.mode === "disabled" && <Alert tone="warning" className="mb-4">Les paiements ne sont pas encore ouverts.</Alert>}

      <div className="grid gap-6 lg:grid-cols-2">
        <Card>
          <CardTitle icon={<CreditCard className="size-4" />}>Ma formule</CardTitle>
          <p className="font-display text-3xl font-extrabold">{ent.plan.name}</p>
          <p className="text-sm text-muted">{formatPrice(ent.plan.price_cents, ent.plan.currency)}{ent.plan.price_cents ? " / mois" : ""}</p>
          {sub && sub.plan_id !== "free" && (
            <div className="mt-3 space-y-1 text-sm">
              <p>Statut : <Badge tone={sub.status === "past_due" ? "warning" : "success"}>{sub.status === "past_due" ? "Paiement en attente" : "Actif"}</Badge> {sub.provider === "demo" && <Badge tone="warning">Démonstration</Badge>}</p>
              {sub.current_period_end && <p className="text-muted">{sub.cancel_at_period_end ? "Se termine le" : "Renouvellement le"} {new Date(sub.current_period_end).toLocaleDateString("fr-FR")}</p>}
            </div>
          )}
        </Card>
        <Card>
          <CardTitle>Crédits IA ce mois-ci</CardTitle>
          <p className="font-display text-3xl font-extrabold">{usage.used} <span className="text-lg text-muted">/ {usage.quota}</span></p>
          <Progress value={pct} className="mt-3" tone={usage.exhausted ? "danger" : usage.warning ? "warning" : "brand"} />
          <p className="mt-2 text-xs text-muted">Renouvellement le {new Date(usage.resets_at).toLocaleDateString("fr-FR")} · {usage.remaining} crédits restants</p>
          {usage.warning && <Alert tone={usage.exhausted ? "danger" : "warning"} className="mt-3">{usage.exhausted ? "Quota atteint : les fonctions IA sont suspendues jusqu'au renouvellement." : "Tu as dépassé 80 % de ton quota mensuel."}</Alert>}
          {Object.keys(usage.by_kind).length > 0 && (
            <ul className="mt-4 space-y-1 text-sm">
              {(Object.entries(usage.by_kind) as [UsageKind, number][]).map(([k, v]) => <li key={k} className="flex justify-between"><span className="text-muted">{USAGE_LABEL[k]}</span><span className="font-semibold">{v}</span></li>)}
            </ul>
          )}
        </Card>
      </div>

      <h2 className="mb-4 mt-10 font-display text-xl font-bold">Changer de formule</h2>
      <PlanActions
        plans={plans}
        currentPlanId={ent.plan.id}
        hasPaid={!!sub && sub.plan_id !== "free" && ["active", "trialing", "past_due"].includes(sub.status)}
        cancelAtPeriodEnd={!!sub?.cancel_at_period_end}
        hasStripeCustomer={!!sub?.stripe_customer_id}
        billingMode={billing.mode}
      />
    </>
  );
}
