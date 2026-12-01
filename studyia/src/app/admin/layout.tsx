import Link from "next/link";
import { ArrowLeft } from "lucide-react";
import { requirePageAdmin } from "@/server/auth";
import { Logo } from "@/components/brand";
import { ThemeToggle } from "@/components/theme";
import { Badge } from "@/components/ui";

export const dynamic = "force-dynamic";

const NAV = [
  { href: "/admin", label: "Vue d'ensemble" },
  { href: "/admin/utilisateurs", label: "Utilisateurs" },
  { href: "/admin/abonnements", label: "Formules & abonnements" },
  { href: "/admin/catalogue", label: "Programmes" },
  { href: "/admin/exercices", label: "Banque d'exercices" },
  { href: "/admin/signalements", label: "Signalements" },
  { href: "/admin/journal", label: "Journal" },
];

/** Le contrôle du rôle administrateur est fait côté serveur (requirePageAdmin + adminRoute pour chaque API). */
export default async function AdminLayout({ children }: { children: React.ReactNode }) {
  await requirePageAdmin();
  return (
    <div className="min-h-dvh">
      <header className="sticky top-0 z-30 border-b border-border bg-surface/90 backdrop-blur-xl">
        <div className="mx-auto flex h-14 max-w-7xl items-center justify-between gap-4 px-4">
          <div className="flex items-center gap-3"><Logo href="/admin" /><Badge tone="danger">Admin</Badge></div>
          <div className="flex items-center gap-2">
            <Link href="/app" className="flex items-center gap-1 text-sm text-muted hover:text-text"><ArrowLeft className="size-4" /> Application</Link>
            <ThemeToggle />
          </div>
        </div>
        <nav className="mx-auto flex max-w-7xl gap-1 overflow-x-auto px-4 pb-2" aria-label="Administration">
          {NAV.map((n) => <Link key={n.href} href={n.href} className="whitespace-nowrap rounded-lg px-3 py-1.5 text-sm font-medium text-muted hover:bg-surface-2 hover:text-text">{n.label}</Link>)}
        </nav>
      </header>
      <main className="mx-auto max-w-7xl px-4 py-8">{children}</main>
    </div>
  );
}
