import Link from "next/link";
import { serviceDb } from "@/server/db";
import { listLevels, listSubjects, CYCLE_LABEL } from "@/server/services/catalog";
import type { Cycle, CurriculumTopic, CurriculumUnit } from "@/lib/types";
import { Badge, Card, CardTitle, PageHeader, cn } from "@/components/ui";
import { AdminAction, AdminForm } from "@/components/admin-client";

const STATUS = { verified: { label: "Vérifié", tone: "success" }, unverified: { label: "Non vérifié", tone: "warning" }, needs_review: { label: "À revoir", tone: "danger" } } as const;
const KIND = { subchapter: "Sous-chapitre", lesson: "Leçon", skill: "Compétence" } as const;

export default async function AdminCatalog({ searchParams }: { searchParams: Promise<{ cycle?: string; subject?: string }> }) {
  const sp = await searchParams;
  const cycle = (["college", "lycee", "universite"].includes(sp.cycle ?? "") ? sp.cycle : "college") as Cycle;
  const [levels, subjects] = await Promise.all([listLevels(true), listSubjects(cycle, true)]);
  const subject = subjects.find((s) => s.id === sp.subject) ?? subjects[0];
  const topics = subject ? await serviceDb().select<CurriculumTopic>("curriculum_topics", { filter: { eq: { subject_id: subject.id } }, order: [{ column: "sort_order" }] }) : [];
  const units = topics.length ? await serviceDb().select<CurriculumUnit>("curriculum_units", { filter: { in: { topic_id: topics.map((t) => t.id) } }, order: [{ column: "sort_order" }] }) : [];
  const cycleLevels = levels.filter((l) => l.cycle === cycle);
  const levelOptions = [{ value: "", label: "Tout le cycle" }, ...cycleLevels.map((l) => ({ value: l.id, label: l.label }))];

  return (
    <>
      <PageHeader title="Programmes pédagogiques" subtitle="Ajoute, modifie et vérifie les matières, chapitres, leçons et compétences. Les contenus non vérifiés sont signalés aux élèves." />
      <div className="mb-4 flex flex-wrap gap-2">
        {(["college", "lycee", "universite"] as Cycle[]).map((c) => <Link key={c} href={`?cycle=${c}`} className={cn("rounded-full border px-4 py-1.5 text-sm font-semibold", c === cycle ? "border-brand bg-brand text-white" : "border-border")}>{CYCLE_LABEL[c]}</Link>)}
      </div>
      <div className="grid gap-6 lg:grid-cols-[280px_1fr]">
        <div className="space-y-4">
          <Card className="p-2">
            <ul>{subjects.map((s) => (
              <li key={s.id}><Link href={`?cycle=${cycle}&subject=${s.id}`} className={cn("flex items-center justify-between rounded-lg px-3 py-2 text-sm", s.id === subject?.id ? "bg-brand-soft font-semibold text-brand" : "hover:bg-surface-2")}><span className="flex items-center gap-2"><span className="size-2.5 rounded-full" style={{ background: s.color }} />{s.name}</span>{!s.is_active && <Badge>inactive</Badge>}</Link></li>
            ))}</ul>
          </Card>
          <Card>
            <CardTitle>Nouvelle matière</CardTitle>
            <AdminForm url="/api/admin/subjects" submitLabel="Ajouter" fields={[{ name: "name", label: "Nom" }, { name: "slug", label: "Identifiant (ex. latin)" }, { name: "category", label: "Catégorie" }, { name: "color", label: "Couleur", defaultValue: "#6366f1" }]} transform={(v) => ({ ...v, cycle })} />
          </Card>
          <Card>
            <CardTitle>Niveaux / formations ({CYCLE_LABEL[cycle]})</CardTitle>
            <ul className="mb-4 space-y-1 text-sm">{cycleLevels.map((l) => <li key={l.id} className="flex justify-between"><span>{l.label} <span className="font-mono text-xs text-muted">{l.id}</span></span>{!l.is_active && <Badge>inactif</Badge>}</li>)}</ul>
            <AdminForm url="/api/admin/levels" submitLabel="Ajouter / modifier" fields={[{ name: "id", label: "Identifiant (ex. bts-ndrc)" }, { name: "label", label: "Libellé" }, { name: "sort_order", label: "Ordre", type: "number", defaultValue: 50 }, { name: "is_active", label: "Actif", type: "checkbox", defaultValue: true }]} transform={(v) => ({ ...v, cycle, sort_order: Number(v.sort_order) })} />
          </Card>
        </div>

        <div className="space-y-4">
          {subject && (
            <Card>
              <CardTitle action={<AdminAction url={`/api/admin/subjects/${subject.id}`} body={{ is_active: !subject.is_active }} label={subject.is_active ? "Désactiver la matière" : "Activer la matière"} variant="ghost" />}>{subject.name} · {topics.length} chapitres</CardTitle>
              <AdminForm url="/api/admin/topics" submitLabel="Ajouter le chapitre" fields={[{ name: "title", label: "Titre du chapitre" }, { name: "level_id", label: "Niveau", type: "select", options: levelOptions }, { name: "source", label: "Source (programme officiel, BO…)" }, { name: "description", label: "Description", type: "textarea" }]} transform={(v) => ({ subject_id: subject.id, title: v.title, level_id: v.level_id || null, source: v.source || null, description: v.description || null })} />
            </Card>
          )}
          {topics.map((t) => (
            <Card key={t.id} className="p-4">
              <div className="flex flex-wrap items-start justify-between gap-2">
                <div>
                  <p className="font-semibold">{t.title}</p>
                  <p className="text-xs text-muted">{t.level_id ? levels.find((l) => l.id === t.level_id)?.label : "Tout le cycle"}{t.source ? ` · ${t.source}` : ""}</p>
                </div>
                <div className="flex flex-wrap items-center gap-2">
                  <Badge tone={STATUS[t.verification_status].tone}>{STATUS[t.verification_status].label}</Badge>
                  {t.verification_status !== "verified" && <AdminAction url={`/api/admin/topics/${t.id}`} body={{ verification_status: "verified" }} label="Valider" variant="secondary" />}
                  {t.verification_status !== "needs_review" && <AdminAction url={`/api/admin/topics/${t.id}`} body={{ verification_status: "needs_review" }} label="À revoir" variant="ghost" />}
                  <AdminAction url={`/api/admin/topics/${t.id}`} method="DELETE" label="Supprimer" variant="ghost" confirmText="Supprimer ce chapitre et ses unités ?" />
                </div>
              </div>
              <ul className="mt-3 space-y-1.5">
                {units.filter((u) => u.topic_id === t.id).map((u) => (
                  <li key={u.id} className="flex items-center justify-between gap-2 rounded-lg bg-surface-2 px-3 py-1.5 text-sm">
                    <span><Badge className="mr-2">{KIND[u.kind]}</Badge>{u.title}</span>
                    <span className="flex items-center gap-1">
                      <Badge tone={STATUS[u.verification_status].tone}>{STATUS[u.verification_status].label}</Badge>
                      {u.verification_status !== "verified" && <AdminAction url={`/api/admin/units/${u.id}`} body={{ verification_status: "verified" }} label="Valider" variant="ghost" />}
                      <AdminAction url={`/api/admin/units/${u.id}`} method="DELETE" label="×" variant="ghost" confirmText="Supprimer cette unité ?" />
                    </span>
                  </li>
                ))}
              </ul>
              <details className="mt-3">
                <summary className="cursor-pointer text-xs font-semibold text-brand">+ Ajouter un sous-chapitre, une leçon ou une compétence</summary>
                <div className="mt-3"><AdminForm url="/api/admin/units" submitLabel="Ajouter" fields={[{ name: "kind", label: "Type", type: "select", options: Object.entries(KIND).map(([value, label]) => ({ value, label })) }, { name: "title", label: "Titre" }, { name: "content", label: "Contenu (facultatif)", type: "textarea" }]} transform={(v) => ({ topic_id: t.id, kind: v.kind, title: v.title, content: v.content || null })} /></div>
              </details>
            </Card>
          ))}
        </div>
      </div>
    </>
  );
}
