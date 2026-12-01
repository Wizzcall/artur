"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { Check } from "lucide-react";
import { Alert, Badge, Button, cn } from "@/components/ui";
import { api, errorMessage } from "@/lib/client-api";
import { formatPrice } from "@/lib/plans";
import type { PlanId, SubscriptionPlan } from "@/lib/types";

export function PlanActions({ plans, currentPlanId, hasPaid, cancelAtPeriodEnd, hasStripeCustomer, billingMode }: {
  plans: SubscriptionPlan[]; currentPlanId: PlanId; hasPaid: boolean; cancelAtPeriodEnd: boolean; hasStripeCustomer: boolean; billingMode: string;
}) {
  const router = useRouter();
  const [busy, setBusy] = useState("");
  const [error, setError] = useState("");
  const [info, setInfo] = useState("");

  async function act(key: string, fn: () => Promise<void>) {
    setBusy(key);
    setError("");
    setInfo("");
    try {
      await fn();
    } catch (e) {
      setError(errorMessage(e));
    }
    setBusy("");
  }

  const choose = (p: SubscriptionPlan) =>
    act(p.id, async () => {
      if (hasPaid) {
        if (!confirm(p.id === "free" ? "Résilier ton abonnement ? Tu gardes l'accès jusqu'à la fin de la période payée." : `Passer à la formule ${p.name} ? Le montant sera ajusté au prorata.`)) return;
        await api("/api/billing/change", { body: { planId: p.id } });
        setInfo(billingMode === "demo" ? "Formule mise à jour." : "Demande envoyée à Stripe : ta formule sera mise à jour dans quelques secondes.");
        router.refresh();
      } else {
        const res = await api<{ url: string }>("/api/billing/checkout", { body: { planId: p.id } });
        window.location.href = res.url;
      }
    });

  return (
    <div className="space-y-4">
      {error && <Alert tone="danger">{error}</Alert>}
      {info && <Alert tone="success">{info}</Alert>}
      <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-4">
        {plans.map((p) => {
          const current = p.id === currentPlanId;
          return (
            <div key={p.id} className={cn("flex flex-col rounded-2xl border bg-surface p-5", current ? "border-brand ring-4 ring-[var(--ring)]" : "border-border")}>
              <div className="flex items-center justify-between"><p className="font-display font-bold">{p.name}</p>{current && <Badge tone="brand">Actuelle</Badge>}</div>
              <p className="mt-2 font-display text-2xl font-extrabold">{formatPrice(p.price_cents, p.currency)}<span className="text-sm font-normal text-muted">{p.price_cents ? " / mois" : ""}</span></p>
              <p className="text-xs font-semibold text-brand">{p.monthly_ai_quota} crédits IA / mois</p>
              <ul className="mt-3 flex-1 space-y-1.5 text-xs">{p.highlights.slice(1).map((h) => <li key={h} className="flex gap-1.5"><Check className="size-3.5 shrink-0 text-success" />{h}</li>)}</ul>
              {!current && !(p.id === "free" && !hasPaid) && (
                <Button className="mt-4" size="sm" variant={p.price_cents > 0 ? "primary" : "outline"} loading={busy === p.id} disabled={billingMode === "disabled" || (p.id === "free" && cancelAtPeriodEnd)} onClick={() => choose(p)}>
                  {p.id === "free" ? (cancelAtPeriodEnd ? "Résiliation programmée" : "Revenir à Découverte") : hasPaid ? `Passer à ${p.name}` : `Souscrire ${p.name}`}
                </Button>
              )}
            </div>
          );
        })}
      </div>
      {hasPaid && (
        <div className="flex flex-wrap gap-3">
          {cancelAtPeriodEnd ? (
            <Button variant="secondary" loading={busy === "resume"} onClick={() => act("resume", async () => { await api("/api/billing/resume", { body: {} }); router.refresh(); })}>Réactiver le renouvellement</Button>
          ) : (
            <Button variant="outline" loading={busy === "cancel"} onClick={() => act("cancel", async () => { if (!confirm("Résilier ? Ton accès reste actif jusqu'à la fin de la période payée.")) return; await api("/api/billing/cancel", { body: {} }); router.refresh(); })}>Résilier mon abonnement</Button>
          )}
          {hasStripeCustomer && billingMode !== "demo" && (
            <Button variant="ghost" loading={busy === "portal"} onClick={() => act("portal", async () => { const r = await api<{ url: string }>("/api/billing/portal", { body: {} }); window.location.href = r.url; })}>Factures et moyen de paiement</Button>
          )}
        </div>
      )}
    </div>
  );
}
