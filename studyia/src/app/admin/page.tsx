import type { Metadata } from "next";
import { globalStats } from "@/server/services/admin";
import { Card, CardTitle, PageHeader, Stat } from "@/components/ui";
import { SignupsChart } from "@/components/admin-charts";
import { USAGE_LABEL, formatPrice } from "@/lib/plans";
import type { UsageKind } from "@/lib/types";
import { aiStatus } from "@/server/ai/providers";
import { backendKind, stripeMode } from "@/lib/env";

export const metadata: Metadata = { title: "Administration" };

export default async function AdminHome() {
  const s = await globalStats();
  const ai = aiStatus();
  return (
    <>
      <PageHeader title="Vue d'ensemble" subtitle={`Base : ${backendKind()} · IA : ${ai.provider}${ai.demo ? " (démo)" : ` (${ai.model})`} · Paiements : ${stripeMode()}`} />
      <div className="grid grid-cols-2 gap-3 lg:grid-cols-4">
        <Stat label="Utilisateurs" value={s.users} hint={`+${s.newUsers7} sur 7 jours`} />
        <Stat label="Questionnaire terminé" value={s.onboarded} hint={s.users ? `${Math.round((s.onboarded / s.users) * 100)} %` : "—"} />
        <Stat label="Actifs IA ce mois" value={s.activeUsersMonth} />
        <Stat label="Revenu mensuel récurrent" value={formatPrice(s.mrrCents) === "Gratuit" ? "0 €" : formatPrice(s.mrrCents)} hint="Abonnements Stripe actifs" />
        <Stat label="Crédits IA consommés (mois)" value={s.usageUnitsMonth} />
        <Stat label="Exercices générés" value={s.exercises} hint={`${s.exAttempts7} réponses sur 7 j`} />
        <Stat label="Évaluations rendues" value={s.assessments} />
        <Stat label="Signalements ouverts" value={s.openReports} hint={`${s.disabled} compte(s) désactivé(s)`} />
      </div>
      <div className="mt-6 grid gap-6 lg:grid-cols-[1.4fr_1fr]">
        <Card>
          <CardTitle>Inscriptions (30 jours)</CardTitle>
          <SignupsChart data={s.signups} />
        </Card>
        <Card>
          <CardTitle>Répartition des formules</CardTitle>
          <table className="w-full text-sm">
            <thead><tr className="text-left text-xs text-muted"><th className="pb-2">Formule</th><th className="pb-2 text-right">Utilisateurs</th><th className="pb-2 text-right">dont démo</th></tr></thead>
            <tbody>{s.byPlan.map((p) => <tr key={p.id} className="border-t border-border"><td className="py-2">{p.name}</td><td className="py-2 text-right font-semibold">{p.count}</td><td className="py-2 text-right text-muted">{p.id === "free" ? "—" : p.demo}</td></tr>)}</tbody>
          </table>
          <p className="mt-6 text-sm font-semibold">Consommation IA par usage (mois)</p>
          <ul className="mt-2 space-y-1 text-sm">
            {Object.entries(s.usageByKind).length ? (Object.entries(s.usageByKind) as [UsageKind, number][]).map(([k, v]) => <li key={k} className="flex justify-between"><span className="text-muted">{USAGE_LABEL[k] ?? k}</span><span>{v}</span></li>) : <li className="text-muted">Aucune consommation.</li>}
          </ul>
        </Card>
      </div>
    </>
  );
}
