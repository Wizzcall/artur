import Link from "next/link";
import { AppShell } from "@/components/app-shell";
import { requirePageUser } from "@/server/auth";
import { getEntitlements, getUsageSummary } from "@/server/services/subscriptions";
import { aiStatus } from "@/server/ai/providers";
import { stripeMode } from "@/lib/env";

export const dynamic = "force-dynamic";

export default async function AppLayout({ children }: { children: React.ReactNode }) {
  const { profile, user } = await requirePageUser();
  const [usage, ent] = await Promise.all([getUsageSummary(profile.id), getEntitlements(profile.id)]);
  const ai = aiStatus();
  const billing = stripeMode();
  const banners = (
    <>
      {ai.demo && (
        <div className="border-b border-warning/30 bg-warning/10 px-4 py-2 text-center text-xs">
          <b>Mode démonstration IA</b> : aucune clé IA configurée. Exercices de maths calculés automatiquement, autres contenus issus d&apos;une banque limitée. <Link href="/ia" className="underline">En savoir plus</Link>
        </div>
      )}
      {usage.warning && (
        <div className="border-b border-warning/30 bg-warning/10 px-4 py-2 text-center text-xs" role="status">
          {usage.exhausted ? "Tu as utilisé tous tes crédits IA ce mois-ci." : `Attention : tu as utilisé ${Math.round(usage.ratio * 100)} % de tes crédits IA ce mois-ci.`}{" "}
          <Link href="/app/abonnement" className="font-semibold underline">Voir les formules</Link>
        </div>
      )}
      {billing === "demo" && ent.subscription?.provider === "demo" && (
        <div className="border-b border-brand/30 bg-brand-soft px-4 py-2 text-center text-xs">Abonnement de démonstration actif : aucun paiement réel n&apos;a été effectué.</div>
      )}
    </>
  );
  return (
    <AppShell
      usage={{ used: usage.used, quota: usage.quota, warning: usage.warning, exhausted: usage.exhausted, planName: ent.plan.name }}
      isAdmin={profile.role === "admin"}
      displayName={profile.display_name || user.email}
      banners={banners}
    >
      {children}
    </AppShell>
  );
}
