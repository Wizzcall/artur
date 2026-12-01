"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { BookMarked, Lock, Printer, Sparkles, Trash2 } from "lucide-react";
import { Alert, Button, ButtonLink, Card, EmptyState } from "@/components/ui";
import { TopicPicker, type PickerSubject, type PickerTopic } from "@/components/topic-picker";
import { MultilineText } from "@/components/markdown";
import { ReportButton } from "@/components/report-button";
import { api, errorMessage } from "@/lib/client-api";
import type { RevisionSheet } from "@/lib/types";

export function SheetsWorkspace({ subjects, topics, sheets, enabled }: { subjects: PickerSubject[]; topics: PickerTopic[]; sheets: RevisionSheet[]; enabled: boolean }) {
  const router = useRouter();
  const [subjectId, setSubjectId] = useState(subjects[0]?.id ?? "");
  const [topicId, setTopicId] = useState(topics.find((t) => t.subject_id === subjects[0]?.id)?.id ?? "");
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");
  const [openId, setOpenId] = useState<string | null>(sheets[0]?.id ?? null);

  async function create(e: React.FormEvent) {
    e.preventDefault();
    setLoading(true);
    setError("");
    try {
      const res = await api<{ sheet: RevisionSheet }>("/api/sheets", { body: { subjectId, topicId } });
      setOpenId(res.sheet.id);
      router.refresh();
    } catch (err) {
      setError(errorMessage(err));
    }
    setLoading(false);
  }

  return (
    <div className="grid gap-6 lg:grid-cols-[320px_1fr]">
      <div className="space-y-4">
        <Card>
          {enabled ? (
            <form onSubmit={create} className="space-y-4">
              <TopicPicker subjects={subjects} topics={topics} subjectId={subjectId} topicId={topicId} onSubject={setSubjectId} onTopic={setTopicId} />
              <Button type="submit" className="w-full" loading={loading} disabled={!topicId}><Sparkles className="size-4" /> Créer la fiche</Button>
              <p className="text-center text-[11px] text-muted">2 crédits IA</p>
              {error && <Alert tone="danger">{error}</Alert>}
            </form>
          ) : (
            <div className="text-center">
              <Lock className="mx-auto size-6 text-muted" />
              <p className="mt-2 text-sm font-semibold">Fonctionnalité Expert et Maximum</p>
              <p className="mt-1 text-xs text-muted">Les fiches de révision avancées sont incluses dans les formules Expert et Maximum.</p>
              <ButtonLink href="/app/abonnement" size="sm" className="mt-4">Voir les formules</ButtonLink>
            </div>
          )}
        </Card>
        {sheets.length > 0 && (
          <Card className="p-2">
            <ul>
              {sheets.map((s) => (
                <li key={s.id}><button onClick={() => setOpenId(s.id)} className={`w-full rounded-lg px-3 py-2 text-left text-sm ${openId === s.id ? "bg-brand-soft font-semibold text-brand" : "hover:bg-surface-2"}`}>{s.title}</button></li>
              ))}
            </ul>
          </Card>
        )}
      </div>

      <div>
        {(() => {
          const s = sheets.find((x) => x.id === openId);
          if (!s) return <EmptyState icon={<BookMarked className="size-5" />} title="Aucune fiche">Choisis un chapitre pour générer ta première fiche de révision.</EmptyState>;
          const c = s.content;
          return (
            <Card className="space-y-5 print:border-0 print:shadow-none">
              <div className="flex items-start justify-between gap-3">
                <h2 className="font-display text-xl font-bold">{s.title}</h2>
                <div className="flex gap-1 print:hidden">
                  <Button variant="ghost" size="sm" onClick={() => window.print()} aria-label="Imprimer"><Printer className="size-4" /></Button>
                  <Button variant="ghost" size="sm" onClick={async () => { if (confirm("Supprimer cette fiche ?")) { await api(`/api/sheets/${s.id}`, { method: "DELETE" }); setOpenId(null); router.refresh(); } }} aria-label="Supprimer"><Trash2 className="size-4" /></Button>
                </div>
              </div>
              <p className="text-sm leading-relaxed">{c.summary}</p>
              <section><h3 className="mb-2 font-semibold text-brand">Points clés</h3><ul className="space-y-1.5 text-sm">{c.key_points.map((k) => <li key={k}>• {k}</li>)}</ul></section>
              {c.definitions.length > 0 && <section><h3 className="mb-2 font-semibold text-brand">Définitions</h3><dl className="space-y-2 text-sm">{c.definitions.map((d) => <div key={d.term}><dt className="font-semibold">{d.term}</dt><dd className="text-muted">{d.definition}</dd></div>)}</dl></section>}
              {c.worked_example && <section><h3 className="mb-2 font-semibold text-brand">Exemple corrigé</h3><MultilineText text={c.worked_example} className="space-y-1 rounded-xl bg-surface-2 p-4 text-sm" /></section>}
              {c.pitfalls.length > 0 && <section><h3 className="mb-2 font-semibold text-brand">Pièges à éviter</h3><ul className="space-y-1.5 text-sm">{c.pitfalls.map((k) => <li key={k}>⚠️ {k}</li>)}</ul></section>}
              {c.quick_quiz.length > 0 && <section><h3 className="mb-2 font-semibold text-brand">Mini-quiz</h3><ul className="space-y-2 text-sm">{c.quick_quiz.map((q) => <li key={q.question}><details><summary className="cursor-pointer">{q.question}</summary><p className="mt-1 text-muted">→ {q.answer}</p></details></li>)}</ul></section>}
              <p className="text-[11px] text-muted">Fiche générée par l&apos;IA : vérifie-la avec ton cours.</p>
              <div className="flex justify-end print:hidden"><ReportButton targetType="content" targetId={s.id} excerpt={s.title} /></div>
            </Card>
          );
        })()}
      </div>
    </div>
  );
}
