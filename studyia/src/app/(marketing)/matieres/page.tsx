import type { Metadata } from "next";
import { Info } from "lucide-react";
import { listSubjects, CYCLE_LABEL } from "@/server/services/catalog";
import { serviceDb } from "@/server/db";
import type { Cycle, CurriculumTopic } from "@/lib/types";
import { ButtonLink } from "@/components/ui";

export const metadata: Metadata = { title: "Matières" };
export const dynamic = "force-dynamic";

export default async function SubjectsPage() {
  const subjects = await listSubjects();
  const topics = await serviceDb().select<CurriculumTopic>("curriculum_topics", {});
  const count = (id: string) => topics.filter((t) => t.subject_id === id).length;
  const verified = topics.filter((t) => t.verification_status === "verified").length;
  return (
    <div className="mx-auto max-w-6xl px-4 py-16">
      <div className="mx-auto max-w-2xl text-center">
        <h1 className="font-display text-4xl font-extrabold tracking-tight">Toutes les matières, du collège à l&apos;université</h1>
        <p className="mt-4 text-muted">Choisis tes matières à l&apos;inscription. Le professeur IA, les exercices et les évaluations s&apos;adaptent à ta classe.</p>
      </div>
      <div className="mx-auto mt-8 flex max-w-3xl gap-3 rounded-2xl border border-warning/40 bg-warning/10 p-4 text-sm">
        <Info className="mt-0.5 size-5 shrink-0 text-warning" />
        <p>
          <b>Transparence :</b> les chapitres proposés sont une base de travail rédigée par l&apos;équipe STUDYIA ({topics.length} chapitres, dont {verified} vérifiés à ce jour).
          Ils ne reprennent pas encore l&apos;intégralité des programmes officiels ; les contenus non vérifiés sont signalés comme tels dans l&apos;application.
        </p>
      </div>
      {(["college", "lycee", "universite"] as Cycle[]).map((cycle) => (
        <section key={cycle} className="mt-14">
          <h2 className="font-display text-2xl font-bold">{CYCLE_LABEL[cycle]}</h2>
          <div className="mt-5 grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
            {subjects.filter((s) => s.cycle === cycle).map((s) => (
              <div key={s.id} className="flex items-center gap-3 rounded-2xl border border-border bg-surface p-4">
                <span className="size-3 shrink-0 rounded-full" style={{ background: s.color }} />
                <div className="min-w-0">
                  <p className="truncate font-semibold">{s.name}</p>
                  <p className="text-xs text-muted">{s.category} · {count(s.id)} chapitre{count(s.id) > 1 ? "s" : ""}</p>
                </div>
              </div>
            ))}
          </div>
        </section>
      ))}
      <div className="mt-16 text-center"><ButtonLink href="/inscription" size="lg">Construire mon programme</ButtonLink></div>
    </div>
  );
}
