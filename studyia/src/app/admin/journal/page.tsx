import { listAudit } from "@/server/services/admin";
import { Card, PageHeader } from "@/components/ui";

export default async function AdminAudit() {
  const logs = await listAudit(200);
  return (
    <>
      <PageHeader title="Journal d'administration" subtitle="Traçabilité des actions sensibles (200 dernières)." />
      <Card className="overflow-x-auto p-0">
        <table className="w-full min-w-[720px] text-sm">
          <thead><tr className="border-b border-border text-left text-xs text-muted"><th className="p-3">Date</th><th className="p-3">Action</th><th className="p-3">Cible</th><th className="p-3">Détails</th></tr></thead>
          <tbody>
            {logs.map((l) => (
              <tr key={l.id} className="border-b border-border last:border-0">
                <td className="p-3 text-muted">{new Date(l.created_at).toLocaleString("fr-FR")}</td>
                <td className="p-3 font-mono text-xs">{l.action}</td>
                <td className="p-3 font-mono text-xs">{l.target}</td>
                <td className="max-w-md truncate p-3 font-mono text-xs text-muted">{l.details ? JSON.stringify(l.details) : ""}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </Card>
    </>
  );
}
