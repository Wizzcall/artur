"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import { AlertTriangle, ClipboardCheck, Play, Send, Timer } from "lucide-react";
import { Alert, Badge, Button, Card, Input, Progress, Textarea, cn } from "@/components/ui";
import { MultilineText } from "@/components/markdown";
import { api, errorMessage } from "@/lib/client-api";
import type { AssessmentQuestion } from "@/lib/types";

type A = { id: string; title: string; duration_minutes: number; questions: AssessmentQuestion[]; total_points: number; subject: string; demo: boolean };

export function TakeAssessment({ assessment, startedAt }: { assessment: A; startedAt: string | null }) {
  const router = useRouter();
  const storageKey = `studyia-assessment-${assessment.id}`;
  const [start, setStart] = useState<string | null>(startedAt);
  const [answers, setAnswers] = useState<Record<string, string>>({});
  const [now, setNow] = useState(() => Date.now());
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState("");
  const submitted = useRef(false);

  useEffect(() => {
    try {
      const saved = localStorage.getItem(storageKey);
      if (saved) setAnswers(JSON.parse(saved));
    } catch {}
  }, [storageKey]);
  useEffect(() => {
    try {
      localStorage.setItem(storageKey, JSON.stringify(answers));
    } catch {}
  }, [answers, storageKey]);

  const remaining = start ? Math.max(0, new Date(start).getTime() + assessment.duration_minutes * 60_000 - now) : assessment.duration_minutes * 60_000;

  const submit = useCallback(async () => {
    if (submitted.current) return;
    submitted.current = true;
    setSubmitting(true);
    setError("");
    try {
      await api(`/api/assessments/${assessment.id}/submit`, { body: { answers } });
      try { localStorage.removeItem(storageKey); } catch {}
      router.push(`/app/evaluations/${assessment.id}/resultats`);
      router.refresh();
    } catch (e) {
      submitted.current = false;
      setError(errorMessage(e));
      setSubmitting(false);
    }
  }, [answers, assessment.id, router, storageKey]);

  useEffect(() => {
    if (!start) return;
    const t = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(t);
  }, [start]);

  // Rendu automatique à la fin du temps
  useEffect(() => {
    if (start && remaining === 0 && !submitted.current) void submit();
  }, [start, remaining, submit]);

  async function begin() {
    setError("");
    try {
      const res = await api<{ attempt: { started_at: string } }>(`/api/assessments/${assessment.id}/start`, { body: {} });
      setStart(res.attempt.started_at);
      setNow(Date.now());
    } catch (e) {
      setError(errorMessage(e));
    }
  }

  const mm = String(Math.floor(remaining / 60000)).padStart(2, "0");
  const ss = String(Math.floor((remaining % 60000) / 1000)).padStart(2, "0");
  const answered = assessment.questions.filter((q) => (answers[q.id] ?? "").trim()).length;

  if (!start) {
    return (
      <Card className="mx-auto max-w-xl p-8 text-center">
        <div className="bg-brand-gradient mx-auto grid size-14 place-items-center rounded-2xl text-white"><ClipboardCheck className="size-7" /></div>
        <h1 className="mt-4 font-display text-2xl font-bold">{assessment.title}</h1>
        <p className="mt-1 text-sm text-muted">{assessment.subject}</p>
        <div className="mt-6 grid grid-cols-3 gap-3 text-sm">
          <div className="rounded-xl bg-surface-2 p-3"><p className="text-xs text-muted">Questions</p><p className="font-display text-lg font-bold">{assessment.questions.length}</p></div>
          <div className="rounded-xl bg-surface-2 p-3"><p className="text-xs text-muted">Durée</p><p className="font-display text-lg font-bold">{assessment.duration_minutes} min</p></div>
          <div className="rounded-xl bg-surface-2 p-3"><p className="text-xs text-muted">Barème</p><p className="font-display text-lg font-bold">{assessment.total_points} pts</p></div>
        </div>
        <p className="mt-6 text-sm text-muted">C&apos;est une évaluation d&apos;entraînement : travaille sans aide pour obtenir une mesure fidèle de ton niveau. Le chronomètre démarre dès que tu cliques et la copie est rendue automatiquement à la fin du temps.</p>
        {assessment.demo && <Alert tone="warning" className="mt-4 text-left">Mode démonstration : questions issues du générateur local.</Alert>}
        {error && <Alert tone="danger" className="mt-4">{error}</Alert>}
        <Button size="lg" className="mt-6" onClick={begin}><Play className="size-4" /> Commencer</Button>
      </Card>
    );
  }

  return (
    <div className="mx-auto max-w-3xl">
      <div className="sticky top-14 z-20 -mx-4 mb-6 border-b border-border bg-bg/90 px-4 py-3 backdrop-blur lg:top-0">
        <div className="flex items-center justify-between gap-3">
          <p className="truncate font-display font-semibold">{assessment.title}</p>
          <span className={cn("flex items-center gap-1.5 rounded-full px-3 py-1 font-mono text-sm font-semibold", remaining < 60_000 ? "bg-danger/15 text-danger" : remaining < 300_000 ? "bg-warning/15 text-warning" : "bg-surface-2")} role="timer" aria-live="off">
            <Timer className="size-4" /> {mm}:{ss}
          </span>
        </div>
        <Progress value={(answered / assessment.questions.length) * 100} className="mt-2 h-1.5" />
        <p className="mt-1 text-xs text-muted">{answered}/{assessment.questions.length} réponses</p>
      </div>

      <div className="space-y-4">
        {assessment.questions.map((q, i) => (
          <Card key={q.id}>
            <div className="flex items-center gap-2">
              <span className="font-display text-sm font-bold">Question {i + 1}</span>
              <Badge>{q.points} pt{q.points > 1 ? "s" : ""}</Badge>
              <Badge tone="brand">{q.skill}</Badge>
            </div>
            <MultilineText text={q.statement} className="mt-2 space-y-1 text-[15px] leading-relaxed" />
            <div className="mt-3">
              {q.answer_type === "choice" && q.choices ? (
                <div className="grid gap-2 sm:grid-cols-2" role="radiogroup">
                  {q.choices.map((c) => (
                    <button key={c} type="button" role="radio" aria-checked={answers[q.id] === c} onClick={() => setAnswers({ ...answers, [q.id]: c })} className={cn("rounded-xl border px-4 py-2.5 text-left text-sm", answers[q.id] === c ? "border-brand bg-brand-soft" : "border-border hover:border-brand/40")}>{c}</button>
                  ))}
                </div>
              ) : q.answer_type === "open" ? (
                <Textarea value={answers[q.id] ?? ""} onChange={(e) => setAnswers({ ...answers, [q.id]: e.target.value })} placeholder="Rédige ta réponse…" maxLength={6000} aria-label={`Réponse ${i + 1}`} />
              ) : (
                <Input value={answers[q.id] ?? ""} onChange={(e) => setAnswers({ ...answers, [q.id]: e.target.value })} placeholder="Ta réponse" aria-label={`Réponse ${i + 1}`} />
              )}
            </div>
          </Card>
        ))}
      </div>

      {error && <Alert tone="danger" className="mt-4">{error}</Alert>}
      <div className="mt-6 flex flex-col items-center gap-2">
        {answered < assessment.questions.length && <p className="flex items-center gap-1.5 text-xs text-warning"><AlertTriangle className="size-3.5" /> {assessment.questions.length - answered} question(s) sans réponse.</p>}
        <Button size="lg" onClick={() => { if (answered === assessment.questions.length || confirm("Certaines questions sont sans réponse. Rendre la copie quand même ?")) void submit(); }} loading={submitting}><Send className="size-4" /> Rendre ma copie</Button>
      </div>
    </div>
  );
}
