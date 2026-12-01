"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { Lock, Sparkles } from "lucide-react";
import { Alert, Button, Card, Label, Select, cn } from "@/components/ui";
import { DIFFICULTIES, TopicPicker, type PickerSubject, type PickerTopic } from "@/components/topic-picker";
import { api, errorMessage } from "@/lib/client-api";

export function AssessmentGenerator({ subjects, topics, custom, maxQuestions, standard }: { subjects: PickerSubject[]; topics: PickerTopic[]; custom: boolean; maxQuestions: number; standard: { difficulty: 1 | 2 | 3; durationMinutes: number; questionCount: number } }) {
  const router = useRouter();
  const [subjectId, setSubjectId] = useState(subjects[0]?.id ?? "");
  const [topicId, setTopicId] = useState(topics.find((t) => t.subject_id === subjects[0]?.id)?.id ?? "");
  const [difficulty, setDifficulty] = useState<1 | 2 | 3>(standard.difficulty);
  const [duration, setDuration] = useState(standard.durationMinutes);
  const [questions, setQuestions] = useState(Math.min(standard.questionCount, maxQuestions));
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    setLoading(true);
    setError("");
    try {
      const res = await api<{ assessment: { id: string } }>("/api/assessments", { body: { subjectId, topicId, difficulty, durationMinutes: duration, questionCount: questions } });
      router.push(`/app/evaluations/${res.assessment.id}`);
    } catch (err) {
      setError(errorMessage(err));
      setLoading(false);
    }
  }

  return (
    <Card className="h-fit">
      <form onSubmit={submit} className="space-y-4">
        <p className="font-display font-semibold">Nouvelle évaluation</p>
        <TopicPicker subjects={subjects} topics={topics} subjectId={subjectId} topicId={topicId} onSubject={setSubjectId} onTopic={setTopicId} />
        <fieldset disabled={!custom} className={cn("space-y-4", !custom && "opacity-60")}>
          <div>
            <Label>Difficulté</Label>
            <div className="grid grid-cols-3 gap-1.5 rounded-xl bg-surface-2 p-1">
              {DIFFICULTIES.map((d) => (
                <button type="button" key={d.value} onClick={() => setDifficulty(d.value)} className={cn("rounded-lg py-1.5 text-xs font-semibold", difficulty === d.value ? "bg-surface text-brand shadow" : "text-muted")}>{d.label}</button>
              ))}
            </div>
          </div>
          <div className="grid grid-cols-2 gap-3">
            <div>
              <Label htmlFor="duration">Durée</Label>
              <Select id="duration" value={duration} onChange={(e) => setDuration(Number(e.target.value))}>
                {[10, 15, 20, 30, 45, 60, 90, 120].map((m) => <option key={m} value={m}>{m} min</option>)}
              </Select>
            </div>
            <div>
              <Label htmlFor="questions">Questions</Label>
              <Select id="questions" value={questions} onChange={(e) => setQuestions(Number(e.target.value))}>
                {Array.from({ length: maxQuestions - 2 }, (_, i) => i + 3).map((n) => <option key={n} value={n}>{n}</option>)}
              </Select>
            </div>
          </div>
        </fieldset>
        {!custom && (
          <p className="flex gap-2 rounded-xl bg-surface-2 p-3 text-xs text-muted">
            <Lock className="mt-0.5 size-3.5 shrink-0" />
            <span>Format standard : {standard.questionCount} questions, {standard.durationMinutes} min, difficulté intermédiaire. Les évaluations personnalisées sont incluses dans les formules <Link href="/app/abonnement" className="font-semibold text-brand">Expert et Maximum</Link>.</span>
          </p>
        )}
        <Button type="submit" className="w-full" loading={loading} disabled={!topicId}><Sparkles className="size-4" /> Générer l&apos;évaluation</Button>
        <p className="text-center text-[11px] text-muted">2 crédits IA · le chronomètre démarre quand tu commences</p>
        {error && <Alert tone="danger">{error}</Alert>}
      </form>
    </Card>
  );
}
