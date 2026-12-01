import { Check, Sparkles } from "lucide-react";
import { ButtonLink, cn } from "@/components/ui";
import { formatPrice } from "@/lib/plans";
import type { SubscriptionPlan } from "@/lib/types";

export function PricingCards({ plans, ctaHref = "/inscription" }: { plans: SubscriptionPlan[]; ctaHref?: string }) {
  return (
    <div className="grid gap-5 md:grid-cols-2 xl:grid-cols-4">
      {plans.map((p) => {
        const featured = p.id === "expert";
        return (
          <div key={p.id} className={cn("relative flex flex-col rounded-3xl border bg-surface p-6", featured ? "border-brand shadow-[0_20px_60px_-25px_var(--brand)]" : "border-border")}>
            {featured && (
              <span className="bg-brand-gradient absolute -top-3 left-6 inline-flex items-center gap-1 rounded-full px-3 py-1 text-xs font-semibold text-white">
                <Sparkles className="size-3.5" /> Le plus choisi
              </span>
            )}
            <p className="font-display text-lg font-bold">{p.name}</p>
            <p className="mt-1 min-h-10 text-sm text-muted">{p.tagline}</p>
            <p className="mt-4 flex items-baseline gap-1">
              <span className="font-display text-4xl font-extrabold">{formatPrice(p.price_cents, p.currency)}</span>
              {p.price_cents > 0 && <span className="text-sm text-muted">/ mois</span>}
            </p>
            <p className="mt-1 text-xs font-semibold text-brand">{p.monthly_ai_quota} crédits IA / mois</p>
            <ul className="mt-5 flex-1 space-y-2.5 text-sm">
              {p.highlights.map((h) => (
                <li key={h} className="flex gap-2">
                  <Check className="mt-0.5 size-4 shrink-0 text-success" />
                  <span>{h}</span>
                </li>
              ))}
            </ul>
            <ButtonLink href={ctaHref} variant={featured ? "primary" : "outline"} className="mt-6 w-full">
              {p.price_cents === 0 ? "Commencer gratuitement" : `Choisir ${p.name}`}
            </ButtonLink>
          </div>
        );
      })}
    </div>
  );
}
