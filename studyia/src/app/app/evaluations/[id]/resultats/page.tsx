import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { CheckCircle2, Clock, Lightbulb, RotateCcw, ThumbsUp, Target, XCircle } from "lucide-react";
import { requirePageUser } from "@/server/auth";
import { getResult } from "@/server/services/assessments";
import { getSubject, getTopic } from "@/server/services/catalog";
import { getEntitlements } from "@/server/services/subscriptions";
import { Badge, ButtonLink, Card, CardTitle, cn } from "@/components/ui";
import { MultilineText } from "@/components/markdown";
import { ReportButton } from "@/components/report-button";

export const metadata: Metadata = { title: "Résultats" };

function mention(s: number) {
  if (s >= 16) return { label: "Excellent travail !", tone: "success" as const };
  if (s >= 14) return { label: "Très bien", tone: "success" as const };
  if (s >= 12) return { label: "Bien", tone: "brand" as const };
  if (s >= 10) return { label: "Les bases sont là", tone: "brand" as const };
  return { label: "À retravailler", tone: "warning" as const };
}

export default async function ResultsPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const { profile } = await requirePageUser();
  const { assessment, attempt } = await getResult(profile.id, id).catch(() => redirect("/app/evaluations"));
  if (!attempt || attempt.status !== "submitted" || !attempt.results || !attempt.analysis) redirect(`/app/evaluations/${id}`);
  const [subject, topic, ent] = await Promise.all([getSubject(assessment.subject_id), assessment.topic_id ? getTopic(assessment.topic_id) : null, getEntitlements(profile.id)]);
  const score = attempt.score_20 ?? 0;
  const m = mention(score);
  const a = attempt.analysis;
  const pct = (score / 20) * 100;
  const time = `${Math.floor(a.time_used_seconds / 60)} min ${String(a.time_used_seconds % 60).padStart(2, "0")} s`;

  return (
    <div className="mx-auto max-w-4xl space-y-6">
      <Card className="overflow-hidden p-0">
        <div className="grid gap-6 p-6 sm:grid-cols-[auto_1fr] sm:items-center sm:p-8">
          <div className="relative mx-auto size-40">
            <svg viewBox="0 0 120 120" className="size-40 -rotate-90" aria-hidden>
              <circle cx="60" cy="60" r="52" fill="none" stroke="var(--surface-2)" strokeWidth="12" />
              <circle cx="60" cy="60" r="52" fill="none" stroke="url(#score-g)" strokeWidth="12" strokeLinecap="round" strokeDasharray={`${(pct / 100) * 326.7} 326.7`} />
              <defs><linearGradient id="score-g"><stop stopColor="#5B4CF5" /><stop offset="1" stopColor="#13B5D6" /></linearGradient></defs>
            </svg>
            <div className="absolute inset-0 grid place-items-center text-center">
              <div><p className="font-display text-4xl font-extrabold">{String(score).replace(".", ",")}</p><p className="text-sm text-muted">/ 20</p></div>
            </div>
          </div>
          <div>
            <Badge tone={m.tone}>{m.label}</Badge>
            <h1 className="mt-2 font-display text-2xl font-bold">{assessment.title}</h1>
            <p className="text-sm text-muted">{subject.name}{topic ? ` · ${topic.title}` : ""}</p>
            <div className="mt-4 flex flex-wrap gap-4 text-sm">
              <span className="flex items-center gap-1.5"><Target className="size-4 text-brand" /> {String(attempt.points_earned).replace(".", ",")} / {assessment.total_points} points</span>
              <span className="flex items-center gap-1.5"><Clock className="size-4 text-brand" /> {time}{a.over_time && <Badge tone="warning">temps dépassé</Badge>}</span>
              <span className="flex items-center gap-1.5"><CheckCircle2 className="size-4 text-success" /> {attempt.results.filter((r) => r.is_correct).length}/{attempt.results.length} réussies</span>
            </div>
            <p className="mt-4 text-sm leading-relaxed">{a.summary}</p>
          </div>
        </div>
      </Card>

      <div className="grid gap-6 md:grid-cols-3">
        <Card><CardTitle icon={<ThumbsUp className="size-4" />}>Points forts</CardTitle><ul className="space-y-1.5 text-sm">{a.strengths.length ? a.strengths.map((s) => <li key={s}>• {s}</li>) : <li className="text-muted">À construire : chaque exercice compte !</li>}</ul></Card>
        <Card><CardTitle icon={<Target className="size-4" />}>À travailler</CardTitle><ul className="space-y-1.5 text-sm">{a.weaknesses.length ? a.weaknesses.map((s) => <li key={s}>• {s}</li>) : <li className="text-muted">Rien de particulier, bravo.</li>}</ul></Card>
        <Card><CardTitle icon={<Lightbulb className="size-4" />}>Conseils</CardTitle><ul className="space-y-1.5 text-sm">{a.advice.map((s) => <li key={s}>• {s}</li>)}</ul></Card>
      </div>
      {!ent.features.detailed_analysis && <p className="text-center text-xs text-muted">Analyse synthétique. L&apos;analyse détaillée par l&apos;IA est incluse dans les formules Expert et Maximum.</p>}

      <Card>
        <CardTitle>Correction détaillée</CardTitle>
        <ol className="space-y-4">
          {assessment.questions.map((q, i) => {
            const r = attempt.results!.find((x) => x.question_id === q.id);
            if (!r) return null;
            return (
              <li key={q.id} className={cn("rounded-xl border p-4", r.is_correct ? "border-success/30" : "border-warning/30")}>
                <div className="flex items-start justify-between gap-3">
                  <p className="font-semibold">Question {i + 1}</p>
                  <span className="flex items-center gap-1 text-sm font-semibold">{r.is_correct ? <CheckCircle2 className="size-4 text-success" /> : <XCircle className="size-4 text-warning" />}{String(r.points_earned).replace(".", ",")}/{r.points}</span>
                </div>
                <MultilineText text={q.statement} className="mt-1 space-y-1 text-sm" />
                <p className="mt-2 text-sm"><span className="text-muted">Ta réponse :</span> {r.answer || <i className="text-muted">sans réponse</i>}</p>
                <p className="mt-1 text-sm"><span className="text-muted">Retour :</span> {r.feedback}</p>
                <details className="mt-2"><summary className="cursor-pointer text-sm font-semibold text-brand">Voir la correction</summary><MultilineText text={r.solution} className="mt-1 space-y-1 text-sm" /></details>
              </li>
            );
          })}
        </ol>
        <div className="mt-4 flex justify-end"><ReportButton targetType="assessment" targetId={assessment.id} excerpt={assessment.title} /></div>
      </Card>

      <div className="flex flex-wrap justify-center gap-3">
        <ButtonLink href="/app/exercices" variant="secondary"><Lightbulb className="size-4" /> S&apos;entraîner sur ce chapitre</ButtonLink>
        <ButtonLink href="/app/evaluations"><RotateCcw className="size-4" /> Nouvelle évaluation</ButtonLink>
      </div>
    </div>
  );
}
