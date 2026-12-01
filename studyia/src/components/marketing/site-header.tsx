import Link from "next/link";
import { Menu } from "lucide-react";
import { Logo } from "@/components/brand";
import { ThemeToggle } from "@/components/theme";
import { ButtonLink } from "@/components/ui";
import { getSessionUser } from "@/server/auth";

const NAV = [
  { href: "/", label: "Accueil" },
  { href: "/#fonctionnalites", label: "Fonctionnalités" },
  { href: "/matieres", label: "Matières" },
  { href: "/tarifs", label: "Tarifs" },
];

export async function SiteHeader() {
  const user = await getSessionUser().catch(() => null);
  return (
    <header className="sticky top-0 z-40 border-b border-border/60 bg-bg/80 backdrop-blur-xl">
      <div className="mx-auto flex h-16 max-w-6xl items-center justify-between gap-4 px-4">
        <Logo />
        <nav className="hidden items-center gap-1 md:flex" aria-label="Navigation principale">
          {NAV.map((n) => (
            <Link key={n.href} href={n.href} className="rounded-lg px-3 py-2 text-sm font-medium text-muted transition hover:bg-surface-2 hover:text-text">
              {n.label}
            </Link>
          ))}
        </nav>
        <div className="flex items-center gap-2">
          <ThemeToggle />
          {user ? (
            <ButtonLink href="/app" size="sm">Mon espace</ButtonLink>
          ) : (
            <>
              <Link href="/connexion" className="hidden rounded-lg px-3 py-2 text-sm font-semibold text-text hover:bg-surface-2 sm:block">Connexion</Link>
              <ButtonLink href="/inscription" size="sm" className="hidden sm:inline-flex">Commencer gratuitement</ButtonLink>
            </>
          )}
          <details className="relative md:hidden">
            <summary className="grid size-9 cursor-pointer list-none place-items-center rounded-xl hover:bg-surface-2" aria-label="Ouvrir le menu">
              <Menu className="size-5" />
            </summary>
            <div className="absolute right-0 mt-2 w-60 rounded-2xl border border-border bg-surface p-2 shadow-xl">
              {NAV.map((n) => (
                <Link key={n.href} href={n.href} className="block rounded-lg px-3 py-2.5 text-sm font-medium hover:bg-surface-2">{n.label}</Link>
              ))}
              {!user && (
                <>
                  <Link href="/connexion" className="block rounded-lg px-3 py-2.5 text-sm font-medium hover:bg-surface-2">Connexion</Link>
                  <ButtonLink href="/inscription" size="sm" className="mt-1 w-full">Commencer gratuitement</ButtonLink>
                </>
              )}
            </div>
          </details>
        </div>
      </div>
    </header>
  );
}

export function SiteFooter() {
  return (
    <footer className="border-t border-border bg-surface">
      <div className="mx-auto grid max-w-6xl gap-8 px-4 py-12 sm:grid-cols-2 lg:grid-cols-4">
        <div>
          <Logo />
          <p className="mt-3 text-sm text-muted">Le coach scolaire intelligent qui s&apos;adapte à ton niveau et à tes objectifs.</p>
        </div>
        <div>
          <p className="mb-3 text-sm font-semibold">Produit</p>
          <ul className="space-y-2 text-sm text-muted">
            <li><Link href="/#fonctionnalites" className="hover:text-text">Fonctionnalités</Link></li>
            <li><Link href="/matieres" className="hover:text-text">Matières</Link></li>
            <li><Link href="/tarifs" className="hover:text-text">Tarifs</Link></li>
          </ul>
        </div>
        <div>
          <p className="mb-3 text-sm font-semibold">Confiance</p>
          <ul className="space-y-2 text-sm text-muted">
            <li><Link href="/ia" className="hover:text-text">Comment fonctionne l&apos;IA</Link></li>
            <li><Link href="/confidentialite" className="hover:text-text">Politique de confidentialité</Link></li>
            <li><Link href="/cgu" className="hover:text-text">Conditions d&apos;utilisation</Link></li>
          </ul>
        </div>
        <div>
          <p className="mb-3 text-sm font-semibold">Engagements</p>
          <p className="text-sm text-muted">Aucune publicité ciblée. Données scolaires jamais revendues. Suppression du compte en un clic.</p>
        </div>
      </div>
      <p className="border-t border-border py-5 text-center text-xs text-muted">© {new Date().getFullYear()} STUDYIA. Les progrès dépendent du travail de chacun : aucune note n&apos;est garantie.</p>
    </footer>
  );
}
