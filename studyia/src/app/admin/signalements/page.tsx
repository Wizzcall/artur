import Link from "next/link";
import { listReports } from "@/server/services/admin";
import { Badge, Card, PageHeader, cn } from "@/components/ui";
import { AdminAction } from "@/components/admin-client";

const TYPE = { exercise: "Exercice", tutor_message: "Réponse du prof IA", assessment: "Évaluation", content: "Contenu", other: "Autre" } as const;

export default async function AdminReports({ searchParams }: { searchParams: Promise<{ status?: string }> }) {
  const { status } = await searchParams;
  const st = (["open", "resolved", "dismissed"].includes(status ?? "") ? status : "open") as "open" | "resolved" | "dismissed";
  const reports = await listReports(st);
  return (
    <>
      <PageHeader title="Signalements" subtitle="Contenus signalés par les élèves (erreurs, contenus inappropriés)." />
      <div className="mb-4 flex gap-2">
        {(["open", "resolved", "dismissed"] as const).map((s) => <Link key={s} href={`?status=${s}`} className={cn("rounded-full border px-4 py-1.5 text-sm font-semibold", s === st ? "border-brand bg-brand text-white" : "border-border")}>{s === "open" ? "Ouverts" : s === "resolved" ? "Traités" : "Rejetés"}</Link>)}
      </div>
      <div className="space-y-3">
        {reports.map((r) => (
          <Card key={r.id} className="p-4">
            <div className="flex flex-wrap items-center gap-2">
              <Badge tone="brand">{TYPE[r.target_type]}</Badge>
              <span className="text-xs text-muted">{r.email} · {new Date(r.created_at).toLocaleString("fr-FR")}</span>
              {r.target_id && <span className="font-mono text-xs text-muted">{r.target_id}</span>}
              <span className="ml-auto flex gap-2">
                {r.status === "open" ? (
                  <>
                    <AdminAction url={`/api/admin/reports/${r.id}`} body={{ status: "resolved", note: null }} label="Marquer traité" variant="secondary" />
                    <AdminAction url={`/api/admin/reports/${r.id}`} body={{ status: "dismissed", note: null }} label="Rejeter" variant="ghost" />
                  </>
                ) : <AdminAction url={`/api/admin/reports/${r.id}`} body={{ status: "open", note: null }} label="Rouvrir" variant="ghost" />}
              </span>
            </div>
            <p className="mt-2 text-sm font-medium">{r.reason}</p>
            {r.excerpt && <p className="mt-2 line-clamp-4 whitespace-pre-wrap rounded-lg bg-surface-2 p-3 text-xs text-muted">{r.excerpt}</p>}
          </Card>
        ))}
        {!reports.length && <p className="text-sm text-muted">Aucun signalement.</p>}
      </div>
    </>
  );
}
