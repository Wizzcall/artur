import Link from "next/link";
import { Logo } from "@/components/brand";
import { ThemeToggle } from "@/components/theme";

export default function AuthLayout({ children }: { children: React.ReactNode }) {
  return (
    <div className="relative grid min-h-dvh lg:grid-cols-2">
      <div className="flex flex-col px-4 py-6 sm:px-10">
        <div className="flex items-center justify-between">
          <Logo />
          <ThemeToggle />
        </div>
        <div className="flex flex-1 items-center justify-center py-10">
          <div className="w-full max-w-sm">{children}</div>
        </div>
        <p className="text-center text-xs text-muted">
          <Link href="/confidentialite" className="hover:underline">Confidentialité</Link> · <Link href="/cgu" className="hover:underline">Conditions</Link> · <Link href="/ia" className="hover:underline">Fonctionnement de l&apos;IA</Link>
        </p>
      </div>
      <div className="bg-brand-gradient relative hidden overflow-hidden lg:block">
        <div className="grid-pattern absolute inset-0 opacity-25" />
        <div className="relative flex h-full flex-col justify-end p-12 text-white">
          <p className="font-display text-4xl font-extrabold leading-tight">Ta réussite scolaire<br />commence ici.</p>
          <p className="mt-4 max-w-md text-white/85">Programme personnalisé, professeur IA disponible à tout moment, exercices et évaluations à ton niveau.</p>
        </div>
      </div>
    </div>
  );
}
