"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { Check, Lock, Plus, RefreshCw, Settings2, Sparkles, Trash2, Wand2 } from "lucide-react";
import { Alert, Badge, Button, Card, CardTitle, Label, Select, cn } from "@/components/ui";
import type { PickerSubject, PickerTopic } from "@/components/topic-picker";
import { api, errorMessage } from "@/lib/client-api";
import { DAILY_MINUTES_OPTIONS, DAY_NAMES, formatMinutes } from "@/lib/plans";
import type { StudyPlan, StudySession } from "@/lib/types";

const ACT: Record<StudySession["activity"], string> = { lesson: "Cours", exercises: "Exercices", review: "Révision", assessment: "Évaluation" };

export function PlanEditor({ plan, sessions, subjects, topics, features, settings }: {
  plan: StudyPlan | null;
  sessions: StudySession[];
  subjects: PickerSubject[];
  topics: PickerTopic[];
  features: { adaptive: boolean; objectives: boolean };
  settings: { dailyMinutes: number; studyDays: number[] };
}) {
  const router = useRouter();
  const [busy, setBusy] = useState("");
  const [error, setError] = useState("");
  const [showSettings, setShowSettings] = useState(false);
  const [daily, setDaily] = useState(settings.dailyMinutes);
  const [days, setDays] = useState<number[]>(settings.studyDays);
  const [adding, setAdding] = useState<number | null>(null);
  const [form, setForm] = useState({ subject_id: subjects[0]?.id ?? "", minutes: 15, activity: "exercises" as StudySession["activity"] });

  const run = async (key: string, fn: () => Promise<unknown>) => {
    setBusy(key);
    setError("");
    try {
      await fn();
      router.refresh();
    } catch (e) {
      setError(errorMessage(e));
    }
    setBusy("");
  };

  const subjectName = (id: string | null) => (id ? subjects.find((s) => s.id === id)?.name ?? "Matière" : "Évaluation d'entraînement");
  const topicTitle = (id: string | null) => (id ? topics.find((t) => t.id === id)?.title : null);
  const weekly = sessions.reduce((a, s) => a + s.minutes, 0);
  const done = sessions.filter((s) => s.status === "done").length;

  return (
    <div className="space-y-6">
      {plan && (
        <Card className="grid gap-4 md:grid-cols-[1fr_auto] md:items-center">
          <div>
            <div className="flex flex-wrap items-center gap-2">
              <Badge tone="brand">{formatMinutes(weekly)} / semaine</Badge>
              <Badge>{done}/{sessions.length} séances faites</Badge>
              <Badge>{plan.generated_by === "adaptive" ? "Adaptatif" : plan.generated_by === "manual" ? "Personnalisé" : "Automatique"}</Badge>
            </div>
            <ul className="mt-3 space-y-1 text-sm text-muted">{plan.summary.rationale.map((r) => <li key={r}>• {r}</li>)}</ul>
          </div>
          <div className="flex flex-wrap gap-2 md:flex-col">
            <Button variant="outline" size="sm" onClick={() => setShowSettings(!showSettings)}><Settings2 className="size-4" /> Mes disponibilités</Button>
            <Button variant="outline" size="sm" loading={busy === "regen"} onClick={() => confirm("Recréer le programme ? Les séances actuelles seront archivées.") && run("regen", () => api("/api/plan", { body: { mode: "initial" } }))}><RefreshCw className="size-4" /> Recalculer</Button>
            <Button variant="secondary" size="sm" loading={busy === "adapt"} disabled={!features.adaptive} onClick={() => run("adapt", () => api("/api/plan", { body: { mode: "adaptive" } }))} title={features.adaptive ? "Ajuste le programme selon tes résultats" : "Formules Expert et Maximum"}>
              {features.adaptive ? <Wand2 className="size-4" /> : <Lock className="size-4" />} Adapter à mes résultats
            </Button>
            <Button variant="secondary" size="sm" loading={busy === "obj"} disabled={!features.objectives} onClick={() => run("obj", () => api("/api/plan/objectives", { body: {} }))} title={features.objectives ? "2 crédits IA" : "Formule Maximum"}>
              {features.objectives ? <Sparkles className="size-4" /> : <Lock className="size-4" />} Objectifs par l&apos;IA
            </Button>
          </div>
        </Card>
      )}

      {showSettings && (
        <Card>
          <CardTitle icon={<Settings2 className="size-4" />}>Mes disponibilités</CardTitle>
          <div className="grid gap-5 md:grid-cols-2">
            <div>
              <Label>Temps par jour</Label>
              <Select value={daily} onChange={(e) => setDaily(Number(e.target.value))}>{DAILY_MINUTES_OPTIONS.map((m) => <option key={m} value={m}>{formatMinutes(m)}</option>)}</Select>
            </div>
            <div>
              <Label>Jours de travail</Label>
              <div className="flex flex-wrap gap-1.5">
                {[1, 2, 3, 4, 5, 6, 7].map((d) => (
                  <button key={d} type="button" onClick={() => setDays(days.includes(d) ? days.filter((x) => x !== d) : [...days, d])} className={cn("rounded-lg border px-2.5 py-1.5 text-xs font-semibold", days.includes(d) ? "border-brand bg-brand text-white" : "border-border")} aria-pressed={days.includes(d)}>{DAY_NAMES[d].slice(0, 3)}</button>
                ))}
              </div>
            </div>
          </div>
          <Button className="mt-5" disabled={!days.length} loading={busy === "settings"} onClick={() => run("settings", async () => {
            await api("/api/profile", { method: "PATCH", body: { dailyMinutes: daily, studyDays: days } });
            await api("/api/plan", { body: { mode: "initial" } });
            setShowSettings(false);
          })}>Enregistrer et recalculer</Button>
        </Card>
      )}

      {error && <Alert tone="danger">{error}</Alert>}

      {!plan ? (
        <Card className="text-center"><p className="text-sm text-muted">Aucun programme actif.</p><Button className="mt-4" loading={busy === "regen"} onClick={() => run("regen", () => api("/api/plan", { body: { mode: "initial" } }))}>Créer mon programme</Button></Card>
      ) : (
        <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-3">
          {[1, 2, 3, 4, 5, 6, 7].map((d) => {
            const list = sessions.filter((s) => s.day_of_week === d);
            const total = list.reduce((a, s) => a + s.minutes, 0);
            return (
              <Card key={d} className={cn("p-4", !list.length && "opacity-70")}>
                <div className="mb-3 flex items-center justify-between">
                  <p className="font-display font-semibold">{DAY_NAMES[d]}</p>
                  <span className="text-xs text-muted">{total ? formatMinutes(total) : "Repos"}</span>
                </div>
                <ul className="space-y-2">
                  {list.map((s) => (
                    <li key={s.id} className={cn("group rounded-xl border border-border p-3", s.status === "done" && "bg-success/5")}>
                      <div className="flex items-start gap-2.5">
                        <button onClick={() => run(`s-${s.id}`, () => api(`/api/plan/sessions/${s.id}`, { method: "PATCH", body: { status: s.status === "done" ? "planned" : "done" } }))} className={cn("mt-0.5 grid size-5 shrink-0 place-items-center rounded-md border-2", s.status === "done" ? "border-success bg-success text-white" : "border-border hover:border-brand")} aria-label={s.status === "done" ? "Marquer comme non faite" : "Marquer comme faite"}>
                          {s.status === "done" && <Check className="size-3" />}
                        </button>
                        <div className="min-w-0 flex-1">
                          <p className={cn("text-sm font-semibold", s.status === "done" && "line-through opacity-70")}>{subjectName(s.subject_id)}</p>
                          <p className="text-xs text-muted">{ACT[s.activity]} · {s.minutes} min{topicTitle(s.topic_id) ? ` · ${topicTitle(s.topic_id)}` : ""}</p>
                          {s.objective && <p className="mt-1 text-xs text-brand">🎯 {s.objective}</p>}
                        </div>
                        <button onClick={() => run(`d-${s.id}`, () => api(`/api/plan/sessions/${s.id}`, { method: "DELETE" }))} className="text-muted opacity-0 transition hover:text-danger group-hover:opacity-100 focus:opacity-100" aria-label="Supprimer la séance"><Trash2 className="size-4" /></button>
                      </div>
                    </li>
                  ))}
                </ul>
                {adding === d ? (
                  <div className="mt-3 space-y-2 rounded-xl bg-surface-2 p-3">
                    <Select value={form.subject_id} onChange={(e) => setForm({ ...form, subject_id: e.target.value })} aria-label="Matière">
                      {subjects.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}
                      <option value="">Évaluation d&apos;entraînement</option>
                    </Select>
                    <div className="grid grid-cols-2 gap-2">
                      <Select value={form.minutes} onChange={(e) => setForm({ ...form, minutes: Number(e.target.value) })} aria-label="Durée">{[15, 30, 45, 60].map((m) => <option key={m} value={m}>{m} min</option>)}</Select>
                      <Select value={form.activity} onChange={(e) => setForm({ ...form, activity: e.target.value as StudySession["activity"] })} aria-label="Activité">{Object.entries(ACT).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</Select>
                    </div>
                    <div className="flex gap-2">
                      <Button size="sm" loading={busy === "add"} onClick={() => run("add", async () => { await api("/api/plan/sessions", { body: { day_of_week: d, subject_id: form.subject_id || null, topic_id: null, minutes: form.minutes, activity: form.subject_id ? form.activity : "assessment" } }); setAdding(null); })}>Ajouter</Button>
                      <Button size="sm" variant="ghost" onClick={() => setAdding(null)}>Annuler</Button>
                    </div>
                  </div>
                ) : (
                  <button onClick={() => setAdding(d)} className="mt-3 flex w-full items-center justify-center gap-1 rounded-xl border border-dashed border-border py-2 text-xs font-medium text-muted hover:border-brand hover:text-brand"><Plus className="size-3.5" /> Ajouter une séance</button>
                )}
              </Card>
            );
          })}
        </div>
      )}
    </div>
  );
}
