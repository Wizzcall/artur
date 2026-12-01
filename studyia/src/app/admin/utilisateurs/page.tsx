import Link from "next/link";
import { requirePageAdmin } from "@/server/auth";
import { listUsers } from "@/server/services/admin";
import { Badge, Card, PageHeader } from "@/components/ui";
import { AdminAction } from "@/components/admin-client";

export default async function AdminUsers({ searchParams }: { searchParams: Promise<{ q?: string; page?: string }> }) {
  const { profile: me } = await requirePageAdmin();
  const { q, page } = await searchParams;
  const data = await listUsers({ q: q?.slice(0, 100), page: Number(page ?? 1) });
  const pages = Math.max(1, Math.ceil(data.total / data.pageSize));
  return (
    <>
      <PageHeader title="Utilisateurs" subtitle={`${data.total} compte(s)`} />
      <form className="mb-4 flex gap-2">
        <input name="q" defaultValue={q} placeholder="Rechercher par e-mail…" className="w-full max-w-sm rounded-xl border border-border bg-surface px-3.5 py-2 text-sm" />
        <button className="rounded-xl bg-brand px-4 text-sm font-semibold text-white">Rechercher</button>
      </form>
      <Card className="overflow-x-auto p-0">
        <table className="w-full min-w-[820px] text-sm">
          <thead><tr className="border-b border-border text-left text-xs text-muted"><th className="p-3">E-mail</th><th className="p-3">Niveau</th><th className="p-3">Formule</th><th className="p-3">Inscription</th><th className="p-3">Statut</th><th className="p-3 text-right">Actions</th></tr></thead>
          <tbody>
            {data.users.map((u) => (
              <tr key={u.id} className="border-b border-border last:border-0">
                <td className="p-3"><p className="font-medium">{u.email}</p>{u.role === "admin" && <Badge tone="danger">admin</Badge>}</td>
                <td className="p-3 text-muted">{u.level_id ?? "—"}</td>
                <td className="p-3">{u.subscription?.plan_id ?? "free"}{u.subscription?.provider === "demo" && <span className="text-xs text-muted"> (démo)</span>}</td>
                <td className="p-3 text-muted">{new Date(u.created_at).toLocaleDateString("fr-FR")}</td>
                <td className="p-3">{u.is_disabled ? <Badge tone="danger">Désactivé</Badge> : <Badge tone="success">Actif</Badge>}</td>
                <td className="p-3">
                  {u.id !== me.id && (
                    <div className="flex justify-end gap-2">
                      <AdminAction url={`/api/admin/users/${u.id}`} body={{ disabled: !u.is_disabled }} label={u.is_disabled ? "Réactiver" : "Désactiver"} variant={u.is_disabled ? "secondary" : "danger"} confirmText={u.is_disabled ? undefined : "Désactiver ce compte ? L'utilisateur ne pourra plus se connecter."} />
                      <AdminAction url={`/api/admin/users/${u.id}`} body={{ role: u.role === "admin" ? "student" : "admin" }} label={u.role === "admin" ? "Retirer admin" : "Rendre admin"} variant="ghost" confirmText="Modifier le rôle de cet utilisateur ?" />
                    </div>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </Card>
      <div className="mt-4 flex items-center justify-between text-sm">
        <span className="text-muted">Page {data.page} / {pages}</span>
        <div className="flex gap-2">
          {data.page > 1 && <Link className="rounded-lg border border-border px-3 py-1.5" href={`?q=${encodeURIComponent(q ?? "")}&page=${data.page - 1}`}>Précédente</Link>}
          {data.page < pages && <Link className="rounded-lg border border-border px-3 py-1.5" href={`?q=${encodeURIComponent(q ?? "")}&page=${data.page + 1}`}>Suivante</Link>}
        </div>
      </div>
    </>
  );
}
