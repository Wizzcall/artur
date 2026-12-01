import Link from "next/link";
import type { Metadata } from "next";
import { Award, BookOpenCheck, CalendarCheck2, ClipboardCheck, Clock, Flame, Lightbulb, Target, TrendingUp, Trophy } from "lucide-react";
import { requirePageUser } from "@/server/auth";
import { getDashboard } from "@/server/services/stats";
import { Badge, ButtonLink, Card, CardTitle, EmptyState, Progress, Stat, cn } from "@/components/ui";
import { ActivityChart, MasteryChart, ScoresChart } from "@/components/charts";
import { SessionCheck } from "./session-check";
import { formatMinutes } from "@/lib/plans";

export const metadata: Metadata = { title: "Tableau de bord" };

const ACTIVITY_LABEL = { lesson: "Cours avec le prof IA", exercises: "Exercices", review: "Révision", assessment: "Évaluation" } as const;
const ACTIVITY_HREF = { lesson: "/app/professeur", exercises: "/app/exercices", review: "/app/exercices", assessment: "/app/evaluations" } as const;
const fr = (n: number) => String(n).replace(".", ",");

export default async function DashboardPage() {
  const { profile } = await requirePageUser();
  const d = await getDashboard(profile);
  const hello = profile.display_name ? `Bonjour ${profile.display_name} 👋` : "Bonjour 👋";

  // Progression vers l'objectif : estimée à partir des notes d'entraînement (pas de la moyenne réelle).
  let goalProgress: number | null = null;
  if (d.practiceAverage !== null && d.targetAverage !== null) {
    const base = d.currentAverage ?? 0;
    goalProgress = d.targetAverage > base ? Math.max(0, Math.min(100, ((d.practiceAverage - base) / (d.targetAverage - base)) * 100)) : 100;
  }

  return (
    <div className="space-y-6">
      <div className="flex flex-col gap-3 sm:flex-row sm:items-end sm:justify-between">
        <div>
          <h1 className="font-display text-2xl font-bold tracking-tight sm:text-3xl">{hello}</h1>
          <p className="mt-1 text-sm text-muted">{d.streak > 0 ? <>Série en cours : <b className="text-text">{d.streak} jour{d.streak > 1 ? "s" : ""}</b> 🔥 Continue comme ça !</> : "Une séance aujourd'hui pour lancer ta série ?"}</p>
        </div>
        <ButtonLink href="/app/professeur"><Lightbulb className="size-4" /> Poser une question</ButtonLink>
      </div>

      {/* Objectif */}
      <Card className="bg-brand-gradient relative overflow-hidden border-0 p-6 text-white">
        <div className="grid-pattern absolute inset-0 opacity-20" />
        <div className="relative grid gap-6 md:grid-cols-[1fr_auto] md:items-center">
          <div>
            <p className="flex items-center gap-2 text-sm font-medium text-white/80"><Target className="size-4" /> Ton objectif</p>
            <p className="mt-1 font-display text-3xl font-extrabold">
              {d.currentAverage !== null ? `${fr(d.currentAverage)}/20` : "—"} → {d.targetAverage !== null ? `${fr(d.targetAverage)}/20` : "—"}
            </p>
            <div className="mt-4 max-w-md">
              <div className="flex justify-between text-xs text-white/80">
                <span>Moyenne d&apos;entraînement STUDYIA : {d.practiceAverage !== null ? `${fr(d.practiceAverage)}/20` : "pas encore d'évaluation"}</span>
                {goalProgress !== null && <span className="font-semibold text-white">{Math.round(goalProgress)} %</span>}
              </div>
              <div className="mt-1.5 h-2 overflow-hidden rounded-full bg-white/20"><div className="h-full rounded-full bg-white" style={{ width: `${goalProgress ?? 0}%` }} /></div>
            </div>
            <p className="mt-3 text-xs text-white/70">Indicateur basé sur tes 5 dernières évaluations d&apos;entraînement. Il ne remplace pas la moyenne calculée par ton établissement.</p>
          </div>
          {d.assessmentsCount === 0 && <ButtonLink href="/app/evaluations" variant="outline" className="border-white/30 bg-white/10 text-white hover:bg-white/20">Faire ma première évaluation</ButtonLink>}
        </div>
      </Card>

      {/* Indicateurs */}
      <div className="grid grid-cols-2 gap-3 lg:grid-cols-4">
        <Stat label="Temps cette semaine" value={formatMinutes(d.weekMinutes)} hint={d.weeklyGoalMinutes ? `Objectif : ${formatMinutes(d.weeklyGoalMinutes)}` : undefined} icon={<Clock className="size-4" />} />
        <Stat label="Exercices réalisés" value={d.exercisesCount} hint={d.exercisesCount ? `${Math.round((d.exercisesCorrect / d.exercisesCount) * 100)} % de réussite` : "Lance-toi !"} icon={<Lightbulb className="size-4" />} />
        <Stat label="Évaluations" value={d.assessmentsCount} hint={d.practiceAverage !== null ? `Moyenne récente ${fr(d.practiceAverage)}/20` : undefined} icon={<ClipboardCheck className="size-4" />} />
        <Stat label="Série" value={`${d.streak} j`} hint="Jours de travail consécutifs" icon={<Flame className="size-4" />} />
      </div>

      <div className="grid gap-6 lg:grid-cols-[1.1fr_1fr]">
        {/* Planning du jour */}
        <Card>
          <CardTitle icon={<CalendarCheck2 className="size-4" />} action={<Link href="/app/programme" className="text-sm font-semibold text-brand hover:underline">Tout le programme</Link>}>Planning du jour</CardTitle>
          {d.todaySessions.length ? (
            <ul className="space-y-2.5">
              {d.todaySessions.map((s) => (
                <li key={s.id} className={cn("flex items-center gap-3 rounded-xl border border-border p-3", s.status === "done" && "opacity-60")}>
                  <SessionCheck id={s.id} done={s.status === "done"} />
                  <div className="min-w-0 flex-1">
                    <p className="truncate text-sm font-semibold">{s.subject_name}{s.topic_title ? ` · ${s.topic_title}` : ""}</p>
                    <p className="text-xs text-muted">{ACTIVITY_LABEL[s.activity]} · {s.minutes} min{s.objective ? ` · ${s.objective}` : ""}</p>
                  </div>
                  <ButtonLink href={ACTIVITY_HREF[s.activity]} size="sm" variant="secondary">Go</ButtonLink>
                </li>
              ))}
            </ul>
          ) : (
            <EmptyState icon={<CalendarCheck2 className="size-5" />} title="Pas de séance prévue aujourd'hui">Profite-en pour te reposer, ou avance sur un chapitre de ton choix.</EmptyState>
          )}
        </Card>

        {/* Dernières corrections */}
        <Card>
          <CardTitle icon={<BookOpenCheck className="size-4" />}>Dernières corrections</CardTitle>
          {d.corrections.length ? (
            <ul className="divide-y divide-border">
              {d.corrections.map((c) => (
                <li key={`${c.kind}-${c.id}-${c.date}`}>
                  <Link href={c.kind === "assessment" ? `/app/evaluations/${c.id}/resultats` : "/app/exercices"} className="flex items-center justify-between gap-3 py-2.5 hover:opacity-80">
                    <div className="min-w-0">
                      <p className="truncate text-sm font-medium">{c.title}</p>
                      <p className="text-xs text-muted">{c.subject} · {new Date(c.date).toLocaleDateString("fr-FR")}</p>
                    </div>
                    <Badge tone={c.ok ? "success" : "warning"}>{c.result}</Badge>
                  </Link>
                </li>
              ))}
            </ul>
          ) : (
            <EmptyState icon={<BookOpenCheck className="size-5" />} title="Aucune correction pour l'instant" action={<ButtonLink href="/app/exercices" size="sm">Faire un exercice</ButtonLink>} />
          )}
        </Card>
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        <Card>
          <CardTitle icon={<TrendingUp className="size-4" />}>Exercices par jour (14 jours)</CardTitle>
          <ActivityChart data={d.activity} />
        </Card>
        <Card>
          <CardTitle icon={<ClipboardCheck className="size-4" />}>Notes d&apos;entraînement</CardTitle>
          {d.scores.length ? <ScoresChart data={d.scores} target={d.targetAverage} /> : <EmptyState icon={<ClipboardCheck className="size-5" />} title="Pas encore de note" action={<ButtonLink href="/app/evaluations" size="sm">Générer une évaluation</ButtonLink>} />}
        </Card>
      </div>

      <div className="grid gap-6 lg:grid-cols-[1.2fr_1fr]">
        <Card>
          <CardTitle icon={<Award className="size-4" />}>Maîtrise par matière</CardTitle>
          {d.mastery.some((m) => m.mastery !== null) ? (
            <MasteryChart data={d.mastery.filter((m) => m.mastery !== null).map((m) => ({ name: m.name, mastery: m.mastery! }))} />
          ) : (
            <p className="text-sm text-muted">L&apos;indice de maîtrise apparaîtra après tes premiers exercices.</p>
          )}
          <div className="mt-5 grid gap-4 sm:grid-cols-2">
            <div>
              <p className="text-xs font-semibold uppercase tracking-wide text-success">Matières maîtrisées</p>
              <p className="mt-1 text-sm">{d.mastered.length ? d.mastered.map((m) => m.name).join(", ") : <span className="text-muted">Au moins 70 % sur 5 exercices.</span>}</p>
            </div>
            <div>
              <p className="text-xs font-semibold uppercase tracking-wide text-warning">À améliorer</p>
              <p className="mt-1 text-sm">{d.toImprove.length ? d.toImprove.map((m) => m.name).join(", ") : <span className="text-muted">Rien à signaler pour l&apos;instant.</span>}</p>
            </div>
          </div>
        </Card>

        <Card>
          <CardTitle icon={<Trophy className="size-4" />}>Badges</CardTitle>
          <ul className="grid grid-cols-2 gap-2.5">
            {d.badges.map((b) => (
              <li key={b.code} className={cn("rounded-xl border p-3", b.earned ? "border-brand/40 bg-brand-soft" : "border-border")} title={b.description}>
                <p className={cn("flex items-center gap-1.5 text-sm font-semibold", !b.earned && "text-muted")}><Trophy className={cn("size-3.5", b.earned ? "text-warning" : "text-muted/50")} />{b.title}</p>
                <p className="mt-0.5 text-[11px] text-muted">{b.description}</p>
                {!b.earned && <Progress value={b.progress * 100} className="mt-2 h-1" />}
              </li>
            ))}
          </ul>
        </Card>
      </div>
    </div>
  );
}
