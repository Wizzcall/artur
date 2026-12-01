import type { Metadata } from "next";
import Link from "next/link";
import { ClipboardCheck } from "lucide-react";
import { requirePageUser } from "@/server/auth";
import { listAssessments, STANDARD_ASSESSMENT } from "@/server/services/assessments";
import { getEntitlements } from "@/server/services/subscriptions";
import { pickerData } from "@/server/services/page-data";
import { Badge, Card, CardTitle, EmptyState, PageHeader } from "@/components/ui";
import { AssessmentGenerator } from "./generator";

export const metadata: Metadata = { title: "Mes évaluations" };

export default async function AssessmentsPage() {
  const { profile } = await requirePageUser();
  const [picker, list, ent] = await Promise.all([pickerData(profile), listAssessments(profile.id), getEntitlements(profile.id)]);
  return (
    <>
      <PageHeader title="Mes évaluations" subtitle="Des évaluations d'entraînement chronométrées, corrigées automatiquement, avec une note sur 20 et des conseils." />
      <div className="grid gap-6 lg:grid-cols-[340px_1fr]">
        <AssessmentGenerator {...picker} custom={ent.features.custom_assessments} maxQuestions={ent.features.max_assessment_questions} standard={STANDARD_ASSESSMENT} />
        <Card>
          <CardTitle icon={<ClipboardCheck className="size-4" />}>Historique</CardTitle>
          {list.length === 0 ? (
            <EmptyState icon={<ClipboardCheck className="size-5" />} title="Aucune évaluation">Génère ta première évaluation d&apos;entraînement pour mesurer ton niveau.</EmptyState>
          ) : (
            <ul className="divide-y divide-border">
              {list.map((a) => {
                const done = a.attempt?.status === "submitted";
                return (
                  <li key={a.id}>
                    <Link href={done ? `/app/evaluations/${a.id}/resultats` : `/app/evaluations/${a.id}`} className="flex items-center justify-between gap-3 py-3 hover:opacity-80">
                      <div className="min-w-0">
                        <p className="truncate text-sm font-semibold">{a.title}</p>
                        <p className="text-xs text-muted">{a.questions.length} questions · {a.duration_minutes} min · {new Date(a.created_at).toLocaleDateString("fr-FR")}</p>
                      </div>
                      {done ? <Badge tone={(a.attempt!.score_20 ?? 0) >= 10 ? "success" : "warning"}>{String(a.attempt!.score_20).replace(".", ",")}/20</Badge> : a.attempt ? <Badge tone="brand">En cours</Badge> : <Badge>À faire</Badge>}
                    </Link>
                  </li>
                );
              })}
            </ul>
          )}
        </Card>
      </div>
    </>
  );
}
