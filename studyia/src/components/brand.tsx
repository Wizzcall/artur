import Link from "next/link";
import { cn } from "./ui";

/** Logo STUDYIA : un « S » tracé comme une trajectoire de progression qui s'élève vers une étoile. */
export function LogoMark({ className }: { className?: string }) {
  return (
    <svg viewBox="0 0 40 40" className={cn("size-9", className)} aria-hidden>
      <defs>
        <linearGradient id="studyia-g" x1="0" y1="0" x2="40" y2="40" gradientUnits="userSpaceOnUse">
          <stop stopColor="#5B4CF5" />
          <stop offset="0.55" stopColor="#7C4DFF" />
          <stop offset="1" stopColor="#13B5D6" />
        </linearGradient>
      </defs>
      <rect width="40" height="40" rx="12" fill="url(#studyia-g)" />
      <path d="M27 13.5c-1.6-1.7-4-2.5-6.6-2.5-3.6 0-6.1 1.9-6.1 4.6 0 6 12.2 3.3 12.2 9.4 0 2.9-2.7 4.8-6.6 4.8-2.9 0-5.4-1-7-2.9" fill="none" stroke="white" strokeWidth="3" strokeLinecap="round" />
      <path d="M30.5 6.5l.9 2 2 .9-2 .9-.9 2-.9-2-2-.9 2-.9z" fill="white" />
    </svg>
  );
}

export function Logo({ href = "/", className }: { href?: string; className?: string }) {
  return (
    <Link href={href} className={cn("flex items-center gap-2.5", className)} aria-label="STUDYIA — accueil">
      <LogoMark />
      <span className="font-display text-lg font-extrabold tracking-tight">
        STUDY<span className="text-gradient">IA</span>
      </span>
    </Link>
  );
}
