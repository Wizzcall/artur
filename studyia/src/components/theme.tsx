"use client";

import { Moon, Sun } from "lucide-react";
import { useEffect, useState } from "react";
import { cn } from "./ui";

/** Script exécuté avant l'affichage pour éviter le flash de thème. */
export const themeScript = `(function(){try{var t=localStorage.getItem('studyia-theme');var d=t?t==='dark':window.matchMedia('(prefers-color-scheme: dark)').matches;document.documentElement.classList.toggle('dark',d);}catch(e){}})();`;

export function ThemeToggle({ className }: { className?: string }) {
  const [dark, setDark] = useState<boolean | null>(null);
  useEffect(() => setDark(document.documentElement.classList.contains("dark")), []);
  const toggle = () => {
    const next = !document.documentElement.classList.contains("dark");
    document.documentElement.classList.toggle("dark", next);
    try {
      localStorage.setItem("studyia-theme", next ? "dark" : "light");
    } catch {}
    setDark(next);
  };
  return (
    <button onClick={toggle} className={cn("grid size-9 place-items-center rounded-xl text-muted transition hover:bg-surface-2 hover:text-text", className)} aria-label={dark ? "Activer le mode clair" : "Activer le mode sombre"} title="Changer de thème">
      {dark ? <Sun className="size-[18px]" /> : <Moon className="size-[18px]" />}
    </button>
  );
}
