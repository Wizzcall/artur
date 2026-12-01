import { listBankExercises } from "@/server/services/admin";
import { listSubjects } from "@/server/services/catalog";
import { Badge, Card, CardTitle, PageHeader } from "@/components/ui";
import { AdminAction, AdminForm } from "@/components/admin-client";

export default async function AdminExercises() {
  const [exercises, subjects] = await Promise.all([listBankExercises(), listSubjects()]);
  const name = (id: string) => subjects.find((s) => s.id === id);
  return (
    <>
      <PageHeader title="Banque d'exercices" subtitle="Exercices rédigés par l'équipe pédagogique. Seuls les exercices vérifiés sont accessibles aux élèves." />
      <Card className="mb-6">
        <CardTitle>Nouvel exercice</CardTitle>
        <AdminForm
          url="/api/admin/exercises"
          submitLabel="Créer (non vérifié)"
          fields={[
            { name: "subject_id", label: "Matière", type: "select", options: subjects.map((s) => ({ value: s.id, label: `${s.name} (${s.cycle})` })) },
            { name: "skill", label: "Compétence" },
            { name: "difficulty", label: "Difficulté", type: "select", options: [{ value: "1", label: "Facile" }, { value: "2", label: "Intermédiaire" }, { value: "3", label: "Difficile" }] },
            { name: "answer_type", label: "Type de réponse", type: "select", options: [{ value: "number", label: "Nombre" }, { value: "text", label: "Texte court" }, { value: "choice", label: "QCM" }, { value: "open", label: "Rédigée" }] },
            { name: "points", label: "Points", type: "number", defaultValue: 2 },
            { name: "expected_answer", label: "Réponse attendue" },
            { name: "statement", label: "Énoncé", type: "textarea" },
            { name: "choices", label: "Choix QCM (un par ligne)", type: "textarea" },
            { name: "hints", label: "Indices progressifs (un par ligne, 1 à 3)", type: "textarea" },
            { name: "solution", label: "Correction détaillée", type: "textarea" },
          ]}
          transform={(v) => ({
            subject_id: v.subject_id, topic_id: null, level_id: null, difficulty: Number(v.difficulty), skill: v.skill, statement: v.statement,
            answer_type: v.answer_type, points: Number(v.points), expected_answer: v.expected_answer, accepted_answers: [],
            choices: v.answer_type === "choice" ? String(v.choices).split("\n").map((s) => s.trim()).filter(Boolean) : null,
            hints: String(v.hints).split("\n").map((s) => s.trim()).filter(Boolean), solution: v.solution,
          })}
        />
      </Card>
      <div className="space-y-3">
        {exercises.map((e) => (
          <Card key={e.id} className="p-4">
            <div className="flex flex-wrap items-center gap-2">
              <Badge tone="brand">{name(e.subject_id)?.name}</Badge><Badge>{e.skill}</Badge>
              <Badge tone={e.verification_status === "verified" ? "success" : "warning"}>{e.verification_status}</Badge>
              <span className="ml-auto flex gap-2">
                {e.verification_status !== "verified" && <AdminAction url={`/api/admin/exercises/${e.id}`} body={{ verification_status: "verified" }} label="Valider" variant="secondary" />}
                {e.verification_status === "verified" && <AdminAction url={`/api/admin/exercises/${e.id}`} body={{ verification_status: "needs_review" }} label="Retirer" variant="ghost" />}
              </span>
            </div>
            <p className="mt-2 whitespace-pre-wrap text-sm">{e.statement}</p>
          </Card>
        ))}
        {!exercises.length && <p className="text-sm text-muted">Aucun exercice dans la banque.</p>}
      </div>
    </>
  );
}
