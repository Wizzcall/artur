import type { Metadata } from "next";
import { Lock, LineChart } from "lucide-react";
import { requirePageUser } from "@/server/auth";
import { getDashboard, getTopicMastery } from "@/server/services/stats";
import { getEntitlements } from "@/server/services/subscriptions";
import { ButtonLink, Card, CardTitle, EmptyState, PageHeader, Progress } from "@/components/ui";
import { formatMinutes } from "@/lib/plans";

export const metadata: Metadata = { title: "Progression" };

export default async function ProgressPage() {
  const { profile } = await requirePageUser();
  const [d, ent] = await Promise.all([getDashboard(profile), getEntitlements(profile.id)]);
  const topics = ent.features.advanced_tracking ? await getTopicMastery(profile.id) : [];
  return (
    <>
      <PageHeader title="Ma progression" subtitle="Indices de maîtrise calculés à partir de tes exercices et évaluations STUDYIA (pas de ta moyenne officielle)." />
      <div className="grid gap-6 lg:grid-cols-2">
        <Card>
          <CardTitle icon={<LineChart className="size-4" />}>Par matière</CardTitle>
          <ul className="space-y-4">
            {d.mastery.map((m) => (
              <li key={m.subject_id}>
                <div className="flex justify-between text-sm"><span className="flex items-center gap-2 font-medium"><span className="size-2.5 rounded-full" style={{ background: m.color }} />{m.name}</span><span className="text-muted">{m.mastery !== null ? `${m.mastery} %` : "—"}</span></div>
                <Progress value={m.mastery ?? 0} className="mt-1.5" tone={m.mastery !== null && m.mastery < 50 ? "warning" : "brand"} />
                <p className="mt-1 text-xs text-muted">{m.attempts} réponse{m.attempts > 1 ? "s" : ""} · {formatMinutes(m.minutes)} de séances validées</p>
              </li>
            ))}
          </ul>
        </Card>
        <Card>
          <CardTitle>Suivi avancé par chapitre</CardTitle>
          {!ent.features.advanced_tracking ? (
            <div className="py-6 text-center">
              <Lock className="mx-auto size-6 text-muted" />
              <p className="mt-2 text-sm font-semibold">Inclus dans la formule Maximum</p>
              <p className="mt-1 text-xs text-muted">Maîtrise détaillée chapitre par chapitre, du plus fragile au plus solide.</p>
              <ButtonLink href="/app/abonnement" size="sm" className="mt-4">Voir les formules</ButtonLink>
            </div>
          ) : topics.length === 0 ? (
            <EmptyState icon={<LineChart className="size-5" />} title="Pas encore de données">Fais des exercices pour voir ta maîtrise par chapitre.</EmptyState>
          ) : (
            <table className="w-full text-sm">
              <thead><tr className="text-left text-xs text-muted"><th className="pb-2">Chapitre</th><th className="pb-2">Maîtrise</th><th className="pb-2 text-right">Réponses</th></tr></thead>
              <tbody>
                {topics.map((t) => (
                  <tr key={t.subject + t.topic} className="border-t border-border">
                    <td className="py-2 pr-2"><p className="font-medium">{t.topic}</p><p className="text-xs text-muted">{t.subject}</p></td>
                    <td className="w-32 py-2"><Progress value={t.mastery} tone={t.mastery < 50 ? "warning" : "brand"} /><span className="text-xs">{t.mastery} %</span></td>
                    <td className="py-2 text-right">{t.attempts}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </Card>
      </div>
    </>
  );
}
