import { listSubscriptions } from "@/server/services/admin";
import { listPlans } from "@/server/services/subscriptions";
import { Badge, Card, CardTitle, PageHeader } from "@/components/ui";
import { AdminForm } from "@/components/admin-client";
import { stripeMode } from "@/lib/env";

const BOOL_FEATURES = [
  ["custom_assessments", "Évaluations personnalisées"], ["deep_correction", "Corrections approfondies"], ["revision_sheets", "Fiches de révision"],
  ["adaptive_plan", "Programme adaptatif"], ["detailed_analysis", "Analyses détaillées"], ["advanced_tracking", "Suivi avancé"], ["ai_session_objectives", "Objectifs de séance IA"],
] as const;

export default async function AdminPlans() {
  const [plans, subs] = await Promise.all([listPlans(true), listSubscriptions()]);
  return (
    <>
      <PageHeader title="Formules & abonnements" subtitle={`Mode de paiement : ${stripeMode()}. Les modifications s'appliquent immédiatement (quotas, fonctionnalités, affichage des tarifs).`} />
      <div className="mb-6 rounded-xl border border-warning/40 bg-warning/10 p-4 text-sm">
        <b>Important :</b> le prix affiché ici n&apos;est pas transmis à Stripe. Pour changer un tarif payé, crée un nouveau <i>Price</i> dans le tableau de bord Stripe, puis colle son identifiant (price_…) ci-dessous. Les abonnés existants restent sur leur ancien prix tant qu&apos;ils ne changent pas de formule.
      </div>
      <div className="grid gap-6 xl:grid-cols-2">
        {plans.map((p) => (
          <Card key={p.id}>
            <CardTitle action={<Badge tone={p.is_active ? "success" : "neutral"}>{p.is_active ? "active" : "inactive"}</Badge>}>{p.name} <span className="font-mono text-xs text-muted">({p.id})</span></CardTitle>
            <AdminForm
              url={`/api/admin/plans/${p.id}`}
              method="PATCH"
              submitLabel="Enregistrer"
              fields={[
                { name: "name", label: "Nom", defaultValue: p.name },
                { name: "tagline", label: "Accroche", defaultValue: p.tagline },
                { name: "price_cents", label: "Prix mensuel (centimes)", type: "number", defaultValue: p.price_cents },
                { name: "monthly_ai_quota", label: "Crédits IA / mois", type: "number", defaultValue: p.monthly_ai_quota },
                { name: "stripe_price_id", label: "Stripe Price ID", defaultValue: p.stripe_price_id ?? "", placeholder: "price_…" },
                { name: "is_active", label: "Formule active", type: "checkbox", defaultValue: p.is_active },
                { name: "max_exercises_per_request", label: "Exercices max / génération", type: "number", defaultValue: p.features.max_exercises_per_request },
                { name: "max_assessment_questions", label: "Questions max / évaluation", type: "number", defaultValue: p.features.max_assessment_questions },
                ...BOOL_FEATURES.map(([k, label]) => ({ name: k, label, type: "checkbox" as const, defaultValue: p.features[k] })),
              ]}
              transform={(v) => ({
                name: v.name, tagline: v.tagline, price_cents: Number(v.price_cents), monthly_ai_quota: Number(v.monthly_ai_quota),
                stripe_price_id: (v.stripe_price_id as string).trim() || null, is_active: v.is_active,
                features: {
                  max_exercises_per_request: Number(v.max_exercises_per_request), max_assessment_questions: Number(v.max_assessment_questions),
                  ...Object.fromEntries(BOOL_FEATURES.map(([k]) => [k, v[k]])),
                },
              })}
            />
          </Card>
        ))}
      </div>
      <Card className="mt-8 overflow-x-auto">
        <CardTitle>Abonnements payants ({subs.length})</CardTitle>
        <table className="w-full min-w-[720px] text-sm">
          <thead><tr className="text-left text-xs text-muted"><th className="pb-2">E-mail</th><th className="pb-2">Formule</th><th className="pb-2">Statut</th><th className="pb-2">Source</th><th className="pb-2">Échéance</th></tr></thead>
          <tbody>
            {subs.map((s) => (
              <tr key={s.id} className="border-t border-border">
                <td className="py-2">{s.email}</td><td className="py-2">{s.plan_id}</td>
                <td className="py-2"><Badge tone={s.status === "active" ? "success" : "warning"}>{s.status}</Badge>{s.cancel_at_period_end && <Badge tone="warning" className="ml-1">résiliation</Badge>}</td>
                <td className="py-2">{s.provider}</td><td className="py-2 text-muted">{s.current_period_end ? new Date(s.current_period_end).toLocaleDateString("fr-FR") : "—"}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </Card>
    </>
  );
}
