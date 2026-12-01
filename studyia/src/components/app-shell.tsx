"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import {
  BookMarked, ClipboardCheck, CreditCard, LayoutDashboard, Lightbulb, LineChart, LogOut, MessageCircleQuestion,
  CalendarCheck2, Shield, UserRound, AlertTriangle,
} from "lucide-react";
import { Logo } from "@/components/brand";
import { ThemeToggle } from "@/components/theme";
import { cn } from "@/components/ui";

export const APP_NAV = [
  { href: "/app", label: "Tableau de bord", short: "Accueil", icon: LayoutDashboard, mobile: true },
  { href: "/app/professeur", label: "Professeur IA", short: "Prof IA", icon: MessageCircleQuestion, mobile: true },
  { href: "/app/exercices", label: "Exercices", short: "Exercices", icon: Lightbulb, mobile: true },
  { href: "/app/evaluations", label: "Mes évaluations", short: "Évals", icon: ClipboardCheck, mobile: true },
  { href: "/app/programme", label: "Mon programme", short: "Programme", icon: CalendarCheck2, mobile: true },
  { href: "/app/fiches", label: "Fiches de révision", short: "Fiches", icon: BookMarked },
  { href: "/app/progression", label: "Progression", short: "Progrès", icon: LineChart },
  { href: "/app/abonnement", label: "Abonnement", short: "Abonnement", icon: CreditCard },
  { href: "/app/compte", label: "Mon compte", short: "Compte", icon: UserRound },
];

export interface ShellUsage {
  used: number;
  quota: number;
  warning: boolean;
  exhausted: boolean;
  planName: string;
}

function isActive(pathname: string, href: string) {
  return href === "/app" ? pathname === "/app" : pathname.startsWith(href);
}

function QuotaMeter({ usage }: { usage: ShellUsage }) {
  const pct = usage.quota ? Math.min(100, (usage.used / usage.quota) * 100) : 100;
  return (
    <Link href="/app/abonnement" className="block rounded-2xl border border-border bg-surface-2/60 p-3.5 transition hover:border-brand/40">
      <div className="flex items-center justify-between text-xs">
        <span className="font-semibold">Crédits IA · {usage.planName}</span>
        <span className={cn("font-mono", usage.warning ? "text-warning" : "text-muted")}>{usage.used}/{usage.quota}</span>
      </div>
      <div className="mt-2 h-1.5 overflow-hidden rounded-full bg-border">
        <div className={cn("h-full rounded-full", usage.exhausted ? "bg-danger" : usage.warning ? "bg-warning" : "bg-brand-gradient")} style={{ width: `${pct}%` }} />
      </div>
      {usage.warning && (
        <p className="mt-2 flex items-center gap-1 text-[11px] font-medium text-warning">
          <AlertTriangle className="size-3" /> {usage.exhausted ? "Quota atteint" : "Plus de 80 % utilisés"}
        </p>
      )}
    </Link>
  );
}

export function AppShell({ children, usage, isAdmin, displayName, banners }: { children: React.ReactNode; usage: ShellUsage; isAdmin: boolean; displayName: string; banners: React.ReactNode }) {
  const pathname = usePathname();
  return (
    <div className="min-h-dvh lg:grid lg:grid-cols-[260px_1fr]">
      <aside className="sticky top-0 hidden h-dvh flex-col border-r border-border bg-surface px-4 py-5 lg:flex">
        <Logo href="/app" className="px-2" />
        <nav className="mt-8 flex-1 space-y-1 overflow-y-auto" aria-label="Navigation de l'application">
          {APP_NAV.map((n) => (
            <Link key={n.href} href={n.href} className={cn("flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-medium transition", isActive(pathname, n.href) ? "bg-brand-soft text-brand" : "text-muted hover:bg-surface-2 hover:text-text")} aria-current={isActive(pathname, n.href) ? "page" : undefined}>
              <n.icon className="size-[18px]" /> {n.label}
            </Link>
          ))}
          {isAdmin && (
            <Link href="/admin" className="flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-medium text-muted hover:bg-surface-2 hover:text-text">
              <Shield className="size-[18px]" /> Administration
            </Link>
          )}
        </nav>
        <QuotaMeter usage={usage} />
        <div className="mt-3 flex items-center justify-between gap-2 px-1">
          <p className="truncate text-sm font-medium">{displayName}</p>
          <div className="flex items-center">
            <ThemeToggle />
            <a href="/api/auth/signout" className="grid size-9 place-items-center rounded-xl text-muted hover:bg-surface-2 hover:text-text" aria-label="Se déconnecter" title="Se déconnecter"><LogOut className="size-[18px]" /></a>
          </div>
        </div>
      </aside>

      <div className="flex min-w-0 flex-col">
        <header className="sticky top-0 z-30 flex h-14 items-center justify-between border-b border-border bg-bg/85 px-4 backdrop-blur-xl lg:hidden">
          <Logo href="/app" />
          <div className="flex items-center gap-1">
            <Link href="/app/abonnement" className={cn("rounded-full px-2.5 py-1 font-mono text-xs", usage.warning ? "bg-warning/15 text-warning" : "bg-surface-2 text-muted")} aria-label="Crédits IA utilisés">{usage.used}/{usage.quota}</Link>
            <ThemeToggle />
            <details className="relative">
              <summary className="grid size-9 cursor-pointer list-none place-items-center rounded-xl hover:bg-surface-2" aria-label="Plus"><UserRound className="size-[18px]" /></summary>
              <div className="absolute right-0 mt-2 w-56 rounded-2xl border border-border bg-surface p-2 shadow-xl">
                {APP_NAV.filter((n) => !n.mobile).map((n) => (
                  <Link key={n.href} href={n.href} className="flex items-center gap-2.5 rounded-lg px-3 py-2.5 text-sm hover:bg-surface-2"><n.icon className="size-4" />{n.label}</Link>
                ))}
                {isAdmin && <Link href="/admin" className="flex items-center gap-2.5 rounded-lg px-3 py-2.5 text-sm hover:bg-surface-2"><Shield className="size-4" />Administration</Link>}
                <a href="/api/auth/signout" className="flex items-center gap-2.5 rounded-lg px-3 py-2.5 text-sm text-danger hover:bg-surface-2"><LogOut className="size-4" />Se déconnecter</a>
              </div>
            </details>
          </div>
        </header>
        {banners}
        <main className="mx-auto w-full max-w-6xl flex-1 px-4 pb-28 pt-6 sm:px-6 lg:pb-10 lg:pt-8">{children}</main>
      </div>

      <nav className="fixed inset-x-0 bottom-0 z-30 grid grid-cols-5 border-t border-border bg-surface/95 pb-[env(safe-area-inset-bottom)] backdrop-blur-xl lg:hidden" aria-label="Navigation mobile">
        {APP_NAV.filter((n) => n.mobile).map((n) => (
          <Link key={n.href} href={n.href} className={cn("flex flex-col items-center gap-0.5 py-2.5 text-[11px] font-medium", isActive(pathname, n.href) ? "text-brand" : "text-muted")}>
            <n.icon className="size-5" />
            {n.short}
          </Link>
        ))}
      </nav>
    </div>
  );
}
