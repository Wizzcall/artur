"use client";

import { Label, Select } from "@/components/ui";

export type PickerSubject = { id: string; name: string };
export type PickerTopic = { id: string; subject_id: string; title: string; verification_status: string };

export function TopicPicker({ subjects, topics, subjectId, topicId, onSubject, onTopic }: {
  subjects: PickerSubject[];
  topics: PickerTopic[];
  subjectId: string;
  topicId: string;
  onSubject: (id: string) => void;
  onTopic: (id: string) => void;
}) {
  const list = topics.filter((t) => t.subject_id === subjectId);
  const current = list.find((t) => t.id === topicId);
  return (
    <>
      <div>
        <Label htmlFor="subject">Matière</Label>
        <Select id="subject" value={subjectId} onChange={(e) => { onSubject(e.target.value); const first = topics.find((t) => t.subject_id === e.target.value); onTopic(first?.id ?? ""); }}>
          {subjects.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}
        </Select>
      </div>
      <div>
        <Label htmlFor="topic">Chapitre</Label>
        <Select id="topic" value={topicId} onChange={(e) => onTopic(e.target.value)} disabled={!list.length}>
          {list.length ? list.map((t) => <option key={t.id} value={t.id}>{t.title}</option>) : <option value="">Aucun chapitre disponible</option>}
        </Select>
        {current && current.verification_status !== "verified" && <p className="mt-1 text-[11px] text-muted">Chapitre non vérifié par l&apos;équipe pédagogique.</p>}
      </div>
    </>
  );
}

export const DIFFICULTIES = [
  { value: 1, label: "Facile" },
  { value: 2, label: "Intermédiaire" },
  { value: 3, label: "Difficile" },
] as const;
