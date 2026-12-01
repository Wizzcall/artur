"use client";

import { useEffect, useRef, useState } from "react";
import { Brain, GraduationCap, RotateCcw, Send, ShieldAlert } from "lucide-react";
import { Alert, Button, Select, cn } from "@/components/ui";
import { Markdown } from "@/components/markdown";
import { ReportButton } from "@/components/report-button";
import { api, errorMessage } from "@/lib/client-api";

type Msg = { role: "user" | "assistant"; content: string };
const STORAGE = "studyia-tutor-v1";

const EXAMPLES = [
  "Explique-moi les fonctions en maths comme si j'étais en 3e.",
  "Je ne comprends rien aux probabilités.",
  "Apprends-moi à faire une introduction de dissertation.",
  "Fais-moi réviser les chapitres de SES.",
];

export function TutorChat({ subjects, levelLabel, demo }: { subjects: { id: string; name: string }[]; levelLabel: string; demo: boolean }) {
  const [messages, setMessages] = useState<Msg[]>([]);
  const [input, setInput] = useState("");
  const [subjectId, setSubjectId] = useState("");
  const [integrity, setIntegrity] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");
  const [usage, setUsage] = useState<{ used: number; quota: number; warning: boolean } | null>(null);
  const endRef = useRef<HTMLDivElement>(null);

  // Conversation conservée uniquement dans ce navigateur (session), jamais sur nos serveurs.
  useEffect(() => {
    try {
      const saved = sessionStorage.getItem(STORAGE);
      if (saved) setMessages(JSON.parse(saved));
    } catch {}
  }, []);
  useEffect(() => {
    try {
      sessionStorage.setItem(STORAGE, JSON.stringify(messages.slice(-30)));
    } catch {}
    endRef.current?.scrollIntoView({ behavior: "smooth", block: "end" });
  }, [messages, loading]);

  async function send(text: string) {
    const content = text.trim();
    if (!content || loading) return;
    const next = [...messages, { role: "user" as const, content: content.slice(0, 4000) }];
    setMessages(next);
    setInput("");
    setError("");
    setLoading(true);
    try {
      const res = await api<{ reply: string; usage: { used: number; quota: number; warning: boolean } }>("/api/tutor", {
        body: { messages: next.slice(-12), integrityMode: integrity, subjectId: subjectId || null },
      });
      setMessages([...next, { role: "assistant", content: res.reply }]);
      setUsage(res.usage);
    } catch (e) {
      setError(errorMessage(e));
      setMessages(next);
    }
    setLoading(false);
  }

  return (
    <div className="flex h-[calc(100dvh-10.5rem)] flex-col lg:h-[calc(100dvh-5rem)]">
      <div className="mb-4 flex flex-wrap items-center gap-3">
        <div className="mr-auto">
          <h1 className="font-display text-2xl font-bold tracking-tight">Professeur IA</h1>
          <p className="text-sm text-muted">Adapté à ta classe{levelLabel ? ` de ${levelLabel}` : ""}. Il t&apos;aide à comprendre et à raisonner, pas à recopier.</p>
        </div>
        <Select value={subjectId} onChange={(e) => setSubjectId(e.target.value)} className="w-auto min-w-44" aria-label="Matière">
          <option value="">Toutes matières</option>
          {subjects.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}
        </Select>
        {messages.length > 0 && (
          <Button variant="ghost" size="sm" onClick={() => { setMessages([]); setError(""); }}><RotateCcw className="size-4" /> Nouvelle discussion</Button>
        )}
      </div>

      <label className={cn("mb-3 flex items-start gap-2.5 rounded-xl border px-3.5 py-2.5 text-sm transition", integrity ? "border-warning/50 bg-warning/10" : "border-border bg-surface")}>
        <input type="checkbox" className="mt-0.5 size-4 accent-[var(--brand)]" checked={integrity} onChange={(e) => setIntegrity(e.target.checked)} />
        <span><b>Je travaille sur un devoir noté ou une évaluation à rendre.</b> <span className="text-muted">Le professeur te guidera avec des explications et des indices, sans rédiger la réponse à ta place.</span></span>
      </label>

      <div className="flex-1 overflow-y-auto rounded-2xl border border-border bg-surface p-4 sm:p-6" aria-live="polite">
        {messages.length === 0 ? (
          <div className="flex h-full flex-col items-center justify-center text-center">
            <div className="bg-brand-gradient grid size-14 place-items-center rounded-2xl text-white"><GraduationCap className="size-7" /></div>
            <p className="mt-4 font-display text-lg font-semibold">Pose ta question, naturellement.</p>
            <p className="mt-1 max-w-md text-sm text-muted">Le professeur explique simplement, donne un exemple, vérifie ta compréhension et te propose un exercice.</p>
            <div className="mt-6 grid w-full max-w-2xl gap-2 sm:grid-cols-2">
              {EXAMPLES.map((e) => (
                <button key={e} onClick={() => send(e)} className="rounded-xl border border-border px-4 py-3 text-left text-sm transition hover:border-brand/50 hover:bg-brand-soft">{e}</button>
              ))}
            </div>
            {demo && <p className="mt-6 text-xs text-warning">Mode démonstration : les réponses sont des modèles génériques tant qu&apos;aucune clé IA n&apos;est configurée.</p>}
          </div>
        ) : (
          <div className="space-y-5">
            {messages.map((m, i) => (
              <div key={i} className={cn("flex gap-3", m.role === "user" && "flex-row-reverse")}>
                {m.role === "assistant" && <div className="bg-brand-gradient grid size-8 shrink-0 place-items-center rounded-xl text-white"><Brain className="size-4" /></div>}
                <div className={cn("max-w-[85%] rounded-2xl px-4 py-3 text-sm leading-relaxed", m.role === "user" ? "bg-brand text-white" : "bg-surface-2")}>
                  {m.role === "assistant" ? <Markdown text={m.content} /> : <p className="whitespace-pre-wrap">{m.content}</p>}
                  {m.role === "assistant" && <div className="mt-2 flex justify-end"><ReportButton targetType="tutor_message" excerpt={m.content} /></div>}
                </div>
              </div>
            ))}
            {loading && (
              <div className="flex gap-3">
                <div className="bg-brand-gradient grid size-8 place-items-center rounded-xl text-white"><Brain className="size-4" /></div>
                <div className="flex items-center gap-1 rounded-2xl bg-surface-2 px-4 py-3">
                  {[0, 1, 2].map((d) => <span key={d} className="typing-dot size-2 rounded-full bg-muted" style={{ animationDelay: `${d * 0.2}s` }} />)}
                </div>
              </div>
            )}
            <div ref={endRef} />
          </div>
        )}
      </div>

      {error && <Alert tone="danger" className="mt-3">{error}</Alert>}
      {usage?.warning && <Alert tone="warning" className="mt-3">Tu as utilisé {usage.used} crédits IA sur {usage.quota} ce mois-ci.</Alert>}

      <form onSubmit={(e) => { e.preventDefault(); send(input); }} className="mt-3 flex items-end gap-2">
        <textarea
          value={input}
          onChange={(e) => setInput(e.target.value)}
          onKeyDown={(e) => { if (e.key === "Enter" && !e.shiftKey) { e.preventDefault(); send(input); } }}
          rows={1}
          maxLength={4000}
          placeholder="Écris ta question… (Entrée pour envoyer)"
          className="max-h-40 min-h-12 flex-1 resize-none rounded-2xl border border-border bg-surface px-4 py-3 text-sm outline-none focus:border-brand focus:ring-4 focus:ring-[var(--ring)]"
          aria-label="Ta question"
        />
        <Button type="submit" className="h-12 w-12 rounded-2xl px-0" disabled={!input.trim()} loading={loading} aria-label="Envoyer"><Send className="size-4" /></Button>
      </form>
      <p className="mt-2 flex items-center gap-1.5 text-[11px] text-muted"><ShieldAlert className="size-3.5" /> N&apos;écris pas d&apos;informations personnelles. L&apos;IA peut se tromper : vérifie avec ton cours. 1 question = 1 crédit.</p>
    </div>
  );
}
