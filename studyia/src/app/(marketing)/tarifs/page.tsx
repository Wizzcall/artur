import type { Metadata } from "next";
import { Check, Minus } from "lucide-react";
import { PricingCards } from "@/components/marketing/pricing-cards";
import { listPlans } from "@/server/services/subscriptions";
import { FEATURE_LABELS, USAGE_COST, USAGE_LABEL, formatPrice } from "@/lib/plans";
import type { PlanFeatures } from "@/lib/types";

export const metadata: Metadata = { title: "Tarifs" };
export const dynamic = "force-dynamic";

export default async function PricingPage() {
  const plans = await listPlans();
  const keys = Object.keys(FEATURE_LABELS) as (keyof PlanFeatures)[];
  return (
    <div className="mx-auto max-w-6xl px-4 py-16">
      <div className="mx-auto max-w-2xl text-center">
        <h1 className="font-display text-4xl font-extrabold tracking-tight">Choisis la formule qui te correspond</h1>
        <p className="mt-4 text-muted">Sans engagement : change de formule ou résilie à tout moment depuis ton espace. Les limites mensuelles sont affichées clairement.</p>
      </div>
      <div className="mt-12"><PricingCards plans={plans} /></div>

      <h2 className="mt-20 font-display text-2xl font-bold">Comparaison détaillée</h2>
      <div className="mt-6 overflow-x-auto rounded-2xl border border-border bg-surface">
        <table className="w-full min-w-[640px] text-sm">
          <thead>
            <tr className="border-b border-border text-left">
              <th className="p-4 font-semibold">Fonctionnalité</th>
              {plans.map((p) => (
                <th key={p.id} className="p-4 text-center font-semibold">{p.name}<div className="text-xs font-normal text-muted">{formatPrice(p.price_cents, p.currency)}{p.price_cents ? " / mois" : ""}</div></th>
              ))}
            </tr>
          </thead>
          <tbody>
            <tr className="border-b border-border bg-brand-soft/40">
              <td className="p-4 font-semibold">Crédits IA par mois</td>
              {plans.map((p) => <td key={p.id} className="p-4 text-center font-bold">{p.monthly_ai_quota}</td>)}
            </tr>
            {keys.map((k) => (
              <tr key={k} className="border-b border-border last:border-0">
                <td className="p-4">{FEATURE_LABELS[k]}</td>
                {plans.map((p) => {
                  const v = p.features[k];
                  return (
                    <td key={p.id} className="p-4 text-center">
                      {typeof v === "number" ? <span className="font-semibold">{v}</span> : v ? <Check className="mx-auto size-5 text-success" aria-label="Inclus" /> : <Minus className="mx-auto size-5 text-muted/50" aria-label="Non inclus" />}
                    </td>
                  );
                })}
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <div className="mt-12 grid gap-6 md:grid-cols-2">
        <div className="rounded-2xl border border-border bg-surface p-6">
          <h3 className="font-display font-semibold">Comment sont comptés les crédits IA ?</h3>
          <ul className="mt-3 space-y-1.5 text-sm text-muted">
            {(Object.keys(USAGE_COST) as (keyof typeof USAGE_COST)[]).map((k) => (
              <li key={k} className="flex justify-between gap-4"><span>{USAGE_LABEL[k]}</span><span className="font-semibold text-text">{USAGE_COST[k]} crédit{USAGE_COST[k] > 1 ? "s" : ""}</span></li>
            ))}
          </ul>
          <p className="mt-3 text-xs text-muted">Les corrections automatiques (réponses numériques, QCM, mots exacts) ne consomment aucun crédit. Les crédits sont renouvelés le 1er de chaque mois ; tu es averti à 80 % de consommation.</p>
        </div>
        <div className="rounded-2xl border border-border bg-surface p-6">
          <h3 className="font-display font-semibold">Questions fréquentes</h3>
          <dl className="mt-3 space-y-3 text-sm">
            <div><dt className="font-semibold">Ma moyenne va-t-elle forcément augmenter ?</dt><dd className="text-muted">Non : STUDYIA t&apos;aide à travailler plus efficacement, mais aucun résultat n&apos;est garanti. Les progrès dépendent de ton travail.</dd></div>
            <div><dt className="font-semibold">Puis-je résilier ?</dt><dd className="text-muted">Oui, à tout moment. Ton accès reste actif jusqu&apos;à la fin de la période payée.</dd></div>
            <div><dt className="font-semibold">Le paiement est-il sécurisé ?</dt><dd className="text-muted">Les paiements sont traités par Stripe. STUDYIA ne stocke jamais tes coordonnées bancaires.</dd></div>
          </dl>
        </div>
      </div>
    </div>
  );
}
