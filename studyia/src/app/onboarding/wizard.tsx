"use client";

import { useEffect, useMemo, useState } from "react";
import { useRouter } from "next/navigation";
import { ArrowLeft, ArrowRight, Building2, CalendarCheck2, Check, GraduationCap, PartyPopper, School } from "lucide-react";
import { Alert, Badge, Button, Card, Input, Label, Progress, Spinner, cn } from "@/components/ui";
import { api, errorMessage } from "@/lib/client-api";
import { DAILY_MINUTES_OPTIONS, DAY_NAMES, formatMinutes } from "@/lib/plans";
import type { Cycle, SchoolLevel, StudySession, StudyPlan } from "@/lib/types";

type SubjectLite = { id: string; name: string; cycle: Cycle; color: string; category: string };
type TopicLite = { id: string; subject_id: string; title: string; verification_status: string };

const CYCLES: { id: Cycle; label: string; icon: typeof School; desc: string }[] = [
  { id: "college", label: "Collège", icon: School, desc: "De la 6e à la 3e" },
  { id: "lycee", label: "Lycée", icon: Building2, desc: "Seconde, Première, Terminale" },
  { id: "universite", label: "Université", icon: GraduationCap, desc: "Licence, Master et autres formations" },
];

const TOTAL = 7;

export function OnboardingWizard({ levels, subjects, initial, alreadyDone }: {
  levels: SchoolLevel[];
  subjects: SubjectLite[];
  initial: { cycle: Cycle | null; levelId: string | null; currentAverage: number | null; targetAverage: number | null; dailyMinutes: number | null; displayName: string | null };
  alreadyDone: boolean;
}) {
  const router = useRouter();
  const [step, setStep] = useState(1);
  const [cycle, setCycle] = useState<Cycle | null>(initial.cycle);
  const [levelId, setLevelId] = useState<string | null>(initial.levelId);
  const [unknownAverage, setUnknownAverage] = useState(initial.currentAverage === null && alreadyDone);
  const [currentAverage, setCurrent] = useState<number>(initial.currentAverage ?? 11);
  const [targetAverage, setTarget] = useState<number>(initial.targetAverage ?? 14);
  const [dailyMinutes, setDaily] = useState<number>(initial.dailyMinutes ?? 30);
  const [subjectIds, setSubjectIds] = useState<string[]>([]);
  const [difficultyIds, setDifficultyIds] = useState<string[]>([]);
  const [displayName, setDisplayName] = useState(initial.displayName ?? "");
  const [topics, setTopics] = useState<TopicLite[] | null>(null);
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(false);
  const [result, setResult] = useState<{ plan: StudyPlan; sessions: StudySession[] } | null>(null);

  const cycleLevels = levels.filter((l) => l.cycle === cycle);
  const cycleSubjects = subjects.filter((s) => s.cycle === cycle);

  useEffect(() => {
    if (step !== 7 || !subjectIds.length) return;
    setTopics(null);
    const qs = new URLSearchParams({ subjectIds: subjectIds.join(","), ...(levelId ? { levelId } : {}) });
    api<{ topics: TopicLite[] }>(`/api/catalog/topics?${qs}`).then((r) => setTopics(r.topics)).catch((e) => setError(errorMessage(e)));
  }, [step, subjectIds, levelId]);

  const canNext = useMemo(() => {
    switch (step) {
      case 1: return !!cycle;
      case 2: return !!levelId && cycleLevels.some((l) => l.id === levelId);
      case 3: return unknownAverage || (currentAverage >= 0 && currentAverage <= 20);
      case 4: return targetAverage >= 0 && targetAverage <= 20;
      case 5: return DAILY_MINUTES_OPTIONS.includes(dailyMinutes as 15);
      case 6: return subjectIds.length > 0;
      default: return true;
    }
  }, [step, cycle, levelId, cycleLevels, unknownAverage, currentAverage, targetAverage, dailyMinutes, subjectIds]);

  const toggle = (list: string[], set: (v: string[]) => void, id: string) => set(list.includes(id) ? list.filter((x) => x !== id) : [...list, id]);

  async function finish() {
    setLoading(true);
    setError("");
    try {
      const res = await api<{ plan: { plan: StudyPlan; sessions: StudySession[] } }>("/api/onboarding", {
        body: {
          cycle, levelId, currentAverage: unknownAverage ? null : currentAverage, targetAverage, dailyMinutes,
          subjectIds, difficultyTopicIds: difficultyIds.filter((id) => topics?.some((t) => t.id === id && subjectIds.includes(t.subject_id))),
          displayName: displayName.trim() || null,
        },
      });
      setResult(res.plan);
    } catch (e) {
      setError(errorMessage(e));
    }
    setLoading(false);
  }

  if (result) return <PlanReady plan={result.plan} sessions={result.sessions} subjects={subjects} onGo={() => { router.push("/app"); router.refresh(); }} />;

  return (
    <Card className="p-6 sm:p-8">
      <div className="mb-6">
        <div className="flex items-center justify-between text-xs font-semibold text-muted">
          <span>Question {step} sur {TOTAL}</span>
          <span>{Math.round((step / TOTAL) * 100)} %</span>
        </div>
        <Progress value={(step / TOTAL) * 100} className="mt-2" />
      </div>

      {error && <Alert tone="danger" className="mb-4">{error}</Alert>}

      <div key={step} className="animate-fade-up">
        {step === 1 && (
          <Step title="Quel est ton niveau scolaire ?">
            <div className="grid gap-3 sm:grid-cols-3">
              {CYCLES.map((c) => (
                <Choice key={c.id} selected={cycle === c.id} onClick={() => { setCycle(c.id); if (cycle !== c.id) { setLevelId(null); setSubjectIds([]); setDifficultyIds([]); } }}>
                  <c.icon className="size-6 text-brand" />
                  <span className="mt-2 font-display font-semibold">{c.label}</span>
                  <span className="text-xs text-muted">{c.desc}</span>
                </Choice>
              ))}
            </div>
          </Step>
        )}

        {step === 2 && (
          <Step title="Quelle est ta classe ou ton année d'études ?">
            <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
              {cycleLevels.map((l) => (
                <Choice key={l.id} selected={levelId === l.id} onClick={() => setLevelId(l.id)}>
                  <span className="font-display font-semibold">{l.label}</span>
                </Choice>
              ))}
            </div>
          </Step>
        )}

        {step === 3 && (
          <Step title="Quelle est ta moyenne actuelle ?" subtitle="C'est une information facultative qui aide à calibrer ton programme. Elle n'est visible que par toi.">
            <AverageSlider value={currentAverage} onChange={setCurrent} disabled={unknownAverage} />
            <label className="mt-5 flex items-center gap-2.5 text-sm">
              <input type="checkbox" className="size-4 accent-[var(--brand)]" checked={unknownAverage} onChange={(e) => setUnknownAverage(e.target.checked)} />
              Je préfère ne pas la renseigner
            </label>
          </Step>
        )}

        {step === 4 && (
          <Step title="Quelle moyenne souhaites-tu atteindre ?" subtitle="Fixe-toi un objectif ambitieux mais réaliste : la progression se construit pas à pas.">
            <AverageSlider value={targetAverage} onChange={setTarget} />
            {!unknownAverage && targetAverage - currentAverage >= 6 && (
              <Alert tone="warning" className="mt-4">Gagner {targetAverage - currentAverage} points est un gros défi. C&apos;est possible avec beaucoup de régularité, mais aucun résultat n&apos;est garanti : un objectif intermédiaire peut être plus motivant.</Alert>
            )}
          </Step>
        )}

        {step === 5 && (
          <Step title="Combien de temps veux-tu consacrer au travail ?">
            <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
              {DAILY_MINUTES_OPTIONS.map((m) => (
                <Choice key={m} selected={dailyMinutes === m} onClick={() => setDaily(m)}>
                  <span className="font-display text-lg font-bold">{formatMinutes(m)}</span>
                  <span className="text-xs text-muted">par jour</span>
                </Choice>
              ))}
            </div>
          </Step>
        )}

        {step === 6 && (
          <Step title="Quelles matières veux-tu travailler ?" subtitle="Sélectionne une ou plusieurs matières.">
            <div className="grid gap-2.5 sm:grid-cols-2">
              {cycleSubjects.map((s) => (
                <button key={s.id} type="button" onClick={() => { toggle(subjectIds, setSubjectIds, s.id); }} className={cn("flex items-center gap-3 rounded-xl border px-4 py-3 text-left text-sm transition", subjectIds.includes(s.id) ? "border-brand bg-brand-soft" : "border-border hover:border-brand/40")} aria-pressed={subjectIds.includes(s.id)}>
                  <span className="size-3 rounded-full" style={{ background: s.color }} />
                  <span className="flex-1 font-medium">{s.name}</span>
                  {subjectIds.includes(s.id) && <Check className="size-4 text-brand" />}
                </button>
              ))}
            </div>
          </Step>
        )}

        {step === 7 && (
          <Step title="Quelles sont tes principales difficultés ?" subtitle="Choisis les chapitres ou compétences qui te posent problème (facultatif).">
            {!topics ? (
              <div className="flex justify-center py-10"><Spinner className="size-6 text-brand" /></div>
            ) : (
              <div className="space-y-5">
                {subjectIds.map((sid) => {
                  const s = subjects.find((x) => x.id === sid)!;
                  const list = topics.filter((t) => t.subject_id === sid);
                  return (
                    <div key={sid}>
                      <p className="mb-2 flex items-center gap-2 text-sm font-semibold"><span className="size-2.5 rounded-full" style={{ background: s.color }} />{s.name}</p>
                      {list.length ? (
                        <div className="flex flex-wrap gap-2">
                          {list.map((t) => (
                            <button key={t.id} type="button" onClick={() => toggle(difficultyIds, setDifficultyIds, t.id)} aria-pressed={difficultyIds.includes(t.id)} className={cn("rounded-full border px-3 py-1.5 text-sm transition", difficultyIds.includes(t.id) ? "border-brand bg-brand text-white" : "border-border hover:border-brand/50")}>
                              {t.title}
                            </button>
                          ))}
                        </div>
                      ) : (
                        <p className="text-sm text-muted">Pas encore de chapitre pour cette matière : le professeur IA pourra t&apos;aider sur n&apos;importe quel sujet.</p>
                      )}
                    </div>
                  );
                })}
                <p className="text-xs text-muted">Chapitres issus de la base STUDYIA, en cours de vérification par l&apos;équipe pédagogique.</p>
                <div className="border-t border-border pt-5">
                  <Label htmlFor="name">Comment veux-tu qu&apos;on t&apos;appelle ? <span className="font-normal text-muted">(facultatif — un prénom ou un pseudo suffit)</span></Label>
                  <Input id="name" maxLength={40} value={displayName} onChange={(e) => setDisplayName(e.target.value)} placeholder="Ex. Léa" />
                </div>
              </div>
            )}
          </Step>
        )}
      </div>

      <div className="mt-8 flex items-center justify-between gap-3">
        <Button variant="ghost" onClick={() => setStep((s) => Math.max(1, s - 1))} disabled={step === 1 || loading}><ArrowLeft className="size-4" /> Retour</Button>
        {step < TOTAL ? (
          <Button onClick={() => setStep((s) => s + 1)} disabled={!canNext}>Continuer <ArrowRight className="size-4" /></Button>
        ) : (
          <Button onClick={finish} loading={loading} disabled={!topics}>Construire mon programme <ArrowRight className="size-4" /></Button>
        )}
      </div>
    </Card>
  );
}

function Step({ title, subtitle, children }: { title: string; subtitle?: string; children: React.ReactNode }) {
  return (
    <div>
      <h1 className="font-display text-2xl font-bold tracking-tight">{title}</h1>
      {subtitle && <p className="mt-1.5 text-sm text-muted">{subtitle}</p>}
      <div className="mt-6">{children}</div>
    </div>
  );
}

function Choice({ selected, onClick, children }: { selected: boolean; onClick: () => void; children: React.ReactNode }) {
  return (
    <button type="button" onClick={onClick} aria-pressed={selected} className={cn("flex flex-col items-center justify-center rounded-2xl border-2 px-4 py-5 text-center transition", selected ? "border-brand bg-brand-soft" : "border-border hover:border-brand/40")}>
      {children}
    </button>
  );
}

function AverageSlider({ value, onChange, disabled }: { value: number; onChange: (v: number) => void; disabled?: boolean }) {
  return (
    <div className={cn("rounded-2xl border border-border p-6", disabled && "opacity-40")}>
      <p className="text-center font-display text-5xl font-extrabold">{String(value).replace(".", ",")}<span className="text-2xl text-muted">/20</span></p>
      <input type="range" min={0} max={20} step={0.5} value={value} disabled={disabled} onChange={(e) => onChange(Number(e.target.value))} className="mt-6 w-full accent-[var(--brand)]" aria-label="Moyenne sur 20" />
      <div className="mt-1 flex justify-between text-xs text-muted"><span>0</span><span>10</span><span>20</span></div>
    </div>
  );
}

function PlanReady({ plan, sessions, subjects, onGo }: { plan: StudyPlan; sessions: StudySession[]; subjects: SubjectLite[]; onGo: () => void }) {
  const days = [...new Set(sessions.map((s) => s.day_of_week))].sort();
  const name = (id: string | null) => (id ? subjects.find((s) => s.id === id)?.name ?? "Matière" : "Évaluation d'entraînement");
  return (
    <Card className="animate-fade-up p-6 sm:p-8">
      <div className="text-center">
        <div className="bg-brand-gradient mx-auto grid size-16 place-items-center rounded-3xl text-white shadow-xl"><PartyPopper className="size-8" /></div>
        <h1 className="mt-5 font-display text-3xl font-extrabold tracking-tight">TON PROGRAMME PERSONNALISÉ EST PRÊT !</h1>
        <p className="mt-2 font-semibold text-brand">{plan.summary.headline}</p>
      </div>
      <ul className="mx-auto mt-6 max-w-xl space-y-1.5 text-sm text-muted">
        {plan.summary.rationale.map((r) => <li key={r} className="flex gap-2"><Check className="mt-0.5 size-4 shrink-0 text-success" />{r}</li>)}
      </ul>
      <div className="mt-8 grid gap-3 sm:grid-cols-2">
        {days.map((d) => (
          <div key={d} className="rounded-2xl border border-border p-4">
            <p className="flex items-center gap-2 font-display font-semibold"><CalendarCheck2 className="size-4 text-brand" />{DAY_NAMES[d]}</p>
            <ul className="mt-2 space-y-1 text-sm">
              {sessions.filter((s) => s.day_of_week === d).map((s) => (
                <li key={s.id} className="flex justify-between gap-2"><span>{name(s.subject_id)}</span><Badge tone={s.activity === "assessment" ? "warning" : "brand"}>{s.minutes} min</Badge></li>
              ))}
            </ul>
          </div>
        ))}
      </div>
      <p className="mt-6 text-center text-xs text-muted">Ton planning est modifiable à tout moment et s&apos;ajuste à tes résultats. Les progrès dépendent de ton travail : aucune note n&apos;est garantie.</p>
      <div className="mt-6 flex justify-center"><Button size="lg" onClick={onGo}>Découvrir mon tableau de bord <ArrowRight className="size-4" /></Button></div>
    </Card>
  );
}
