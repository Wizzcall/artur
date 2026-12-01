"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { FlaskConical } from "lucide-react";
import { Alert, Button, ButtonLink, Card } from "@/components/ui";
import { api, errorMessage } from "@/lib/client-api";
import { formatPrice } from "@/lib/plans";

export function DemoCheckout({ plan }: { plan: { id: string; name: string; price_cents: number; currency: string; quota: number } }) {
  const router = useRouter();
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");
  return (
    <Card className="mx-auto max-w-md p-8 text-center">
      <div className="mx-auto grid size-14 place-items-center rounded-2xl bg-warning/15 text-warning"><FlaskConical className="size-7" /></div>
      <h1 className="mt-4 font-display text-2xl font-bold">Paiement de démonstration</h1>
      <p className="mt-2 text-sm text-muted">Stripe n&apos;est pas configuré sur cette instance : <b>aucun paiement réel ne sera effectué</b> et aucune donnée bancaire n&apos;est demandée.</p>
      <div className="mt-6 rounded-2xl bg-surface-2 p-4 text-left text-sm">
        <div className="flex justify-between"><span>Formule {plan.name}</span><span className="font-semibold">{formatPrice(plan.price_cents, plan.currency)} / mois</span></div>
        <div className="mt-1 flex justify-between text-muted"><span>Crédits IA</span><span>{plan.quota} / mois</span></div>
      </div>
      {error && <Alert tone="danger" className="mt-4">{error}</Alert>}
      <Button className="mt-6 w-full" loading={loading} onClick={async () => {
        setLoading(true);
        try {
          await api("/api/billing/demo-confirm", { body: { planId: plan.id } });
          router.push("/app/abonnement");
          router.refresh();
        } catch (e) {
          setError(errorMessage(e));
          setLoading(false);
        }
      }}>Simuler le paiement</Button>
      <ButtonLink href="/app/abonnement" variant="ghost" className="mt-2 w-full">Annuler</ButtonLink>
    </Card>
  );
}
