"use client";

import { useState } from "react";
import { CheckCircle2, Lightbulb, Sparkles, XCircle } from "lucide-react";
import { Alert, Badge, Button, Card, EmptyState, Input, Label, Select, Textarea, cn } from "@/components/ui";
import { DIFFICULTIES, TopicPicker, type PickerSubject, type PickerTopic } from "@/components/topic-picker";
import { MultilineText } from "@/components/markdown";
import { ReportButton } from "@/components/report-button";
import { api, errorMessage } from "@/lib/client-api";
import type { Exercise, ExerciseAttempt } from "@/lib/types";

type PublicExercise = Exercise & { revealed_hints: string[]; last_attempt: ExerciseAttempt | null; solution?: string };

export function ExerciseWorkspace({ subjects, topics, initial, maxCount, levelLabel }: { subjects: PickerSubject[]; topics: PickerTopic[]; initial: PublicExercise[]; maxCount: number; levelLabel: string }) {
  const [subjectId, setSubjectId] = useState(subjects[0]?.id ?? "");
  const [topicId, setTopicId] = useState(topics.find((t) => t.subject_id === subjects[0]?.id)?.id ?? "");
  const [difficulty, setDifficulty] = useState<1 | 2 | 3>(2);
  const [count, setCount] = useState(Math.min(3, maxCount));
  const [items, setItems] = useState<PublicExercise[]>(initial);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");

  async function generate(e: React.FormEvent) {
    e.preventDefault();
    setLoading(true);
    setError("");
    try {
      const res = await api<{ exercises: PublicExercise[] }>("/api/exercises", { body: { subjectId, topicId, difficulty, count } });
      setItems((prev) => [...res.exercises, ...prev]);
    } catch (err) {
      setError(errorMessage(err));
    }
    setLoading(false);
  }

  if (!subjects.length) return <EmptyState icon={<Lightbulb className="size-5" />} title="Aucune matière choisie">Ajoute des matières depuis « Mon compte » pour générer des exercices.</EmptyState>;

  return (
    <div className="grid gap-6 lg:grid-cols-[320px_1fr]">
      <Card className="h-fit lg:sticky lg:top-6">
        <form onSubmit={generate} className="space-y-4">
          <div>
            <Label>Classe</Label>
            <Input value={levelLabel} disabled />
          </div>
          <TopicPicker subjects={subjects} topics={topics} subjectId={subjectId} topicId={topicId} onSubject={setSubjectId} onTopic={setTopicId} />
          <div>
            <Label>Difficulté</Label>
            <div className="grid grid-cols-3 gap-1.5 rounded-xl bg-surface-2 p-1">
              {DIFFICULTIES.map((d) => (
                <button type="button" key={d.value} onClick={() => setDifficulty(d.value)} className={cn("rounded-lg py-1.5 text-xs font-semibold transition", difficulty === d.value ? "bg-surface text-brand shadow" : "text-muted")}>{d.label}</button>
              ))}
            </div>
          </div>
          <div>
            <Label htmlFor="count">Nombre d&apos;exercices</Label>
            <Select id="count" value={count} onChange={(e) => setCount(Number(e.target.value))}>
              {Array.from({ length: maxCount }, (_, i) => i + 1).map((n) => <option key={n} value={n}>{n}</option>)}
            </Select>
            <p className="mt-1 text-[11px] text-muted">Jusqu&apos;à {maxCount} par génération avec ta formule · 1 crédit IA par génération.</p>
          </div>
          <Button type="submit" className="w-full" loading={loading} disabled={!topicId}><Sparkles className="size-4" /> Générer</Button>
          {error && <Alert tone="danger">{error}</Alert>}
        </form>
      </Card>

      <div className="space-y-4">
        {items.length === 0 ? (
          <EmptyState icon={<Lightbulb className="size-5" />} title="Aucun exercice pour l'instant">Choisis un chapitre et une difficulté, puis clique sur « Générer ».</EmptyState>
        ) : (
          items.map((ex, i) => <ExerciseCard key={ex.id} exercise={ex} index={items.length - i} />)
        )}
      </div>
    </div>
  );
}

function ExerciseCard({ exercise, index }: { exercise: PublicExercise; index: number }) {
  const [answer, setAnswer] = useState(exercise.last_attempt?.answer ?? "");
  const [hints, setHints] = useState<string[]>(exercise.revealed_hints);
  const [result, setResult] = useState<{ attempt: ExerciseAttempt; solution: string; expected_answer: string } | null>(
    exercise.last_attempt && exercise.solution ? { attempt: exercise.last_attempt, solution: exercise.solution, expected_answer: "" } : null,
  );
  const [busy, setBusy] = useState<"" | "hint" | "submit">("");
  const [error, setError] = useState("");

  async function hint() {
    setBusy("hint");
    setError("");
    try {
      const res = await api<{ hint: string }>(`/api/exercises/${exercise.id}/hint`, { body: { index: hints.length } });
      setHints([...hints, res.hint]);
    } catch (e) {
      setError(errorMessage(e));
    }
    setBusy("");
  }

  async function submit() {
    setBusy("submit");
    setError("");
    try {
      const res = await api<{ attempt: ExerciseAttempt; solution: string; expected_answer: string }>(`/api/exercises/${exercise.id}/answer`, { body: { answer, hintsUsed: hints.length } });
      setResult(res);
    } catch (e) {
      setError(errorMessage(e));
    }
    setBusy("");
  }

  const diff = DIFFICULTIES.find((d) => d.value === exercise.difficulty)?.label;
  const ok = result?.attempt.is_correct;

  return (
    <Card className={cn("transition", result && (ok ? "border-success/40" : "border-warning/40"))}>
      <div className="flex flex-wrap items-center gap-2">
        <span className="font-display text-sm font-bold">Exercice {index}</span>
        <Badge tone="brand">{diff}</Badge>
        <Badge>{exercise.skill}</Badge>
        <Badge>{exercise.points} pt{exercise.points > 1 ? "s" : ""}</Badge>
        {exercise.source === "demo" && <Badge tone="warning">Démo</Badge>}
        {exercise.verification_status !== "verified" && <Badge>Généré par IA · non vérifié</Badge>}
      </div>
      <MultilineText text={exercise.statement} className="mt-3 space-y-1 text-[15px] leading-relaxed" />

      {!result && (
        <div className="mt-4 space-y-3">
          {exercise.answer_type === "choice" && exercise.choices ? (
            <div className="grid gap-2 sm:grid-cols-2" role="radiogroup">
              {exercise.choices.map((c) => (
                <button key={c} type="button" role="radio" aria-checked={answer === c} onClick={() => setAnswer(c)} className={cn("rounded-xl border px-4 py-2.5 text-left text-sm transition", answer === c ? "border-brand bg-brand-soft" : "border-border hover:border-brand/40")}>{c}</button>
              ))}
            </div>
          ) : exercise.answer_type === "open" ? (
            <Textarea value={answer} onChange={(e) => setAnswer(e.target.value)} placeholder="Rédige ta réponse…" maxLength={6000} aria-label="Ta réponse" />
          ) : (
            <Input value={answer} onChange={(e) => setAnswer(e.target.value)} placeholder={exercise.answer_type === "number" ? "Ta réponse (nombre ou fraction, ex. 3,5 ou 7/2)" : "Ta réponse"} aria-label="Ta réponse" onKeyDown={(e) => e.key === "Enter" && submit()} />
          )}

          {hints.map((h, i) => (
            <div key={i} className="flex gap-2 rounded-xl bg-brand-soft px-3.5 py-2.5 text-sm"><Lightbulb className="mt-0.5 size-4 shrink-0 text-brand" /><span><b>Indice {i + 1} :</b> {h}</span></div>
          ))}
          {error && <Alert tone="danger">{error}</Alert>}
          <div className="flex flex-wrap gap-2">
            <Button onClick={submit} loading={busy === "submit"} disabled={!answer.trim()}>Valider ma réponse</Button>
            {hints.length < exercise.hint_count && <Button variant="secondary" onClick={hint} loading={busy === "hint"}><Lightbulb className="size-4" /> Indice ({hints.length + 1}/{exercise.hint_count})</Button>}
          </div>
          {exercise.answer_type === "open" && <p className="text-[11px] text-muted">Réponse rédigée : correction par l&apos;IA (1 crédit).</p>}
        </div>
      )}

      {result && (
        <div className="mt-4 space-y-3">
          <div className={cn("flex items-start gap-2 rounded-xl px-4 py-3 text-sm", ok ? "bg-success/10" : "bg-warning/10")}>
            {ok ? <CheckCircle2 className="mt-0.5 size-5 shrink-0 text-success" /> : <XCircle className="mt-0.5 size-5 shrink-0 text-warning" />}
            <div>
              <p className="font-semibold">{result.attempt.feedback.summary}</p>
              <p className="mt-1 text-muted">Ta réponse : « {result.attempt.answer || "—"} » · Note : {String(result.attempt.score).replace(".", ",")}/{exercise.points}</p>
              {result.attempt.feedback.errors?.map((er) => <p key={er} className="mt-1">• {er}</p>)}
              {result.attempt.feedback.advice && <p className="mt-1">💡 {result.attempt.feedback.advice}</p>}
            </div>
          </div>
          <details className="rounded-xl border border-border p-4" open={!ok}>
            <summary className="cursor-pointer text-sm font-semibold">Correction détaillée</summary>
            <MultilineText text={result.solution} className="mt-2 space-y-1 text-sm leading-relaxed" />
          </details>
        </div>
      )}
      <div className="mt-3 flex justify-end"><ReportButton targetType="exercise" targetId={exercise.id} excerpt={exercise.statement} /></div>
    </Card>
  );
}
