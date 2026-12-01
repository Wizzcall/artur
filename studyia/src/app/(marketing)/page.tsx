import Link from "next/link";
import {
  ArrowRight, BarChart3, BookOpenCheck, Brain, CalendarCheck2, CheckCircle2, ClipboardCheck, GraduationCap,
  Lightbulb, LineChart, MessageCircleQuestion, ShieldCheck, Sparkles, Target, Timer, Trophy,
} from "lucide-react";
import { ButtonLink, Card } from "@/components/ui";
import { PricingCards } from "@/components/marketing/pricing-cards";
import { listPlans } from "@/server/services/subscriptions";

export const dynamic = "force-dynamic";

const FEATURES = [
  { icon: MessageCircleQuestion, title: "Professeur IA personnel", text: "Pose tes questions comme à un prof : il explique simplement, donne un exemple, vérifie que tu as compris et te fait raisonner." },
  { icon: CalendarCheck2, title: "Programme sur mesure", text: "Ton planning hebdomadaire est construit selon ton temps disponible, tes matières, tes difficultés et ton objectif." },
  { icon: Lightbulb, title: "Exercices illimités*", text: "Des exercices originaux à ton niveau, avec indices progressifs et corrections détaillées. *dans la limite de ton quota mensuel." },
  { icon: ClipboardCheck, title: "Évaluations chronométrées", text: "Entraîne-toi en conditions réelles : chronomètre, barème, note sur 20, analyse de tes erreurs et conseils." },
  { icon: LineChart, title: "Progression visible", text: "Un tableau de bord clair : temps de travail, maîtrise par matière, évolution de tes notes d'entraînement." },
  { icon: Trophy, title: "Motivation au quotidien", text: "Séries de travail, badges pédagogiques et objectifs du jour pour garder le rythme sans pression." },
];

export default async function HomePage() {
  const plans = await listPlans().catch(() => []);
  return (
    <>
      {/* HERO */}
      <section className="relative overflow-hidden">
        <div className="hero-glow absolute inset-0" />
        <div className="grid-pattern absolute inset-0" />
        <div className="relative mx-auto grid max-w-6xl items-center gap-12 px-4 pb-20 pt-14 lg:grid-cols-[1.1fr_1fr] lg:pt-24">
          <div className="animate-fade-up">
            <span className="inline-flex items-center gap-2 rounded-full border border-border bg-surface/80 px-3 py-1 text-xs font-semibold text-brand backdrop-blur">
              <Sparkles className="size-3.5" /> Coach scolaire propulsé par l&apos;IA · Collège · Lycée · Université
            </span>
            <h1 className="mt-6 font-display text-4xl font-extrabold leading-[1.05] tracking-tight sm:text-6xl">
              TA RÉUSSITE SCOLAIRE <span className="text-gradient">COMMENCE ICI.</span>
            </h1>
            <p className="mt-6 max-w-xl text-lg text-muted">
              Un coach intelligent qui comprend ton niveau, tes objectifs et tes difficultés pour construire le programme de travail qui te correspond.
            </p>
            <div className="mt-8 flex flex-col gap-3 sm:flex-row">
              <ButtonLink href="/inscription" size="lg">
                Construire mon programme <ArrowRight className="size-4" />
              </ButtonLink>
              <ButtonLink href="/#fonctionnalites" size="lg" variant="outline">Découvrir les fonctionnalités</ButtonLink>
            </div>
            <ul className="mt-8 flex flex-wrap gap-x-6 gap-y-2 text-sm text-muted">
              <li className="flex items-center gap-1.5"><CheckCircle2 className="size-4 text-success" /> Gratuit pour commencer</li>
              <li className="flex items-center gap-1.5"><CheckCircle2 className="size-4 text-success" /> Sans publicité</li>
              <li className="flex items-center gap-1.5"><CheckCircle2 className="size-4 text-success" /> Programme prêt en 2 minutes</li>
            </ul>
          </div>
          <HeroPreview />
        </div>
      </section>

      {/* FONCTIONNALITÉS */}
      <section id="fonctionnalites" className="mx-auto max-w-6xl scroll-mt-20 px-4 py-20">
        <SectionTitle eyebrow="Fonctionnalités" title="Tout ce qu'il faut pour progresser, au même endroit" subtitle="STUDYIA combine un professeur IA, un générateur d'exercices et d'évaluations, et un programme qui s'adapte à toi." />
        <div className="mt-12 grid gap-5 sm:grid-cols-2 lg:grid-cols-3">
          {FEATURES.map((f, i) => (
            <Card key={f.title} className="animate-fade-up group p-6 transition hover:-translate-y-1 hover:border-brand/40 hover:shadow-lg" style={{ animationDelay: `${i * 80}ms` }}>
              <div className="bg-brand-gradient grid size-11 place-items-center rounded-xl text-white shadow-lg transition group-hover:scale-105">
                <f.icon className="size-5" />
              </div>
              <h3 className="mt-4 font-display text-lg font-semibold">{f.title}</h3>
              <p className="mt-2 text-sm leading-relaxed text-muted">{f.text}</p>
            </Card>
          ))}
        </div>
      </section>

      {/* EXEMPLES */}
      <section className="border-y border-border bg-surface/60 py-20">
        <div className="mx-auto max-w-6xl px-4">
          <SectionTitle eyebrow="Exemples" title="À quoi ressemble ton accompagnement" subtitle="Exemples illustratifs : les progrès dépendent du travail de chacun et ne sont jamais garantis." />
          <div className="mt-12 grid gap-5 lg:grid-cols-2">
            <ExampleGoal />
            <ExamplePlan />
            <ExampleAssessment />
            <ExampleProgress />
          </div>
        </div>
      </section>

      {/* COMMENT ÇA MARCHE */}
      <section className="mx-auto max-w-6xl px-4 py-20">
        <SectionTitle eyebrow="En 3 étapes" title="Ton programme personnalisé en 2 minutes" />
        <div className="mt-12 grid gap-5 md:grid-cols-3">
          {[
            { icon: GraduationCap, t: "1. Dis-nous qui tu es", d: "Ta classe, ta moyenne actuelle, ton objectif, ton temps disponible et tes matières." },
            { icon: Target, t: "2. Indique tes difficultés", d: "Choisis les chapitres et compétences qui te posent problème." },
            { icon: Brain, t: "3. Travaille avec ton coach", d: "Suis ton programme, pose tes questions, entraîne-toi : le planning s'ajuste à tes résultats." },
          ].map((s) => (
            <div key={s.t} className="rounded-2xl border border-border bg-surface p-6">
              <s.icon className="size-7 text-brand" />
              <h3 className="mt-4 font-display font-semibold">{s.t}</h3>
              <p className="mt-2 text-sm text-muted">{s.d}</p>
            </div>
          ))}
        </div>
      </section>

      {/* TARIFS */}
      {plans.length > 0 && (
        <section className="border-t border-border bg-surface/60 py-20">
          <div className="mx-auto max-w-6xl px-4">
            <SectionTitle eyebrow="Tarifs" title="Des formules accessibles, sans engagement" subtitle="Commence gratuitement. Change de formule ou résilie à tout moment." />
            <div className="mt-12"><PricingCards plans={plans} /></div>
            <p className="mt-6 text-center text-sm"><Link className="font-semibold text-brand hover:underline" href="/tarifs">Comparer toutes les formules en détail →</Link></p>
          </div>
        </section>
      )}

      {/* CONFIANCE */}
      <section className="mx-auto max-w-6xl px-4 py-20">
        <div className="grid items-center gap-10 rounded-3xl border border-border bg-surface p-8 md:grid-cols-[auto_1fr] md:p-12">
          <div className="bg-brand-gradient grid size-20 place-items-center rounded-3xl text-white"><ShieldCheck className="size-10" /></div>
          <div>
            <h2 className="font-display text-2xl font-bold">Pensé pour les élèves, y compris les plus jeunes</h2>
            <ul className="mt-4 grid gap-3 text-sm text-muted sm:grid-cols-2">
              <li className="flex gap-2"><CheckCircle2 className="mt-0.5 size-4 shrink-0 text-success" />Seulement les données utiles : ni nom complet, ni adresse, ni établissement.</li>
              <li className="flex gap-2"><CheckCircle2 className="mt-0.5 size-4 shrink-0 text-success" />Aucune donnée personnelle transmise à l&apos;IA : uniquement ton niveau et tes matières.</li>
              <li className="flex gap-2"><CheckCircle2 className="mt-0.5 size-4 shrink-0 text-success" />Aucune publicité ciblée, données scolaires jamais revendues.</li>
              <li className="flex gap-2"><CheckCircle2 className="mt-0.5 size-4 shrink-0 text-success" />Export et suppression de ton compte à tout moment.</li>
            </ul>
            <Link href="/ia" className="mt-5 inline-block text-sm font-semibold text-brand hover:underline">Comment fonctionne notre IA →</Link>
          </div>
        </div>
      </section>

      {/* CTA FINAL */}
      <section className="px-4 pb-24">
        <div className="bg-brand-gradient relative mx-auto max-w-5xl overflow-hidden rounded-3xl px-8 py-14 text-center text-white">
          <div className="grid-pattern absolute inset-0 opacity-20" />
          <h2 className="relative font-display text-3xl font-extrabold sm:text-4xl">Prêt à construire ton programme ?</h2>
          <p className="relative mx-auto mt-3 max-w-xl text-white/85">Réponds à 7 questions et découvre un planning pensé pour toi.</p>
          <ButtonLink href="/inscription" size="lg" variant="outline" className="relative mt-8 border-white/30 bg-white text-[#2a1fa8] hover:bg-white/90">
            Commencer gratuitement <ArrowRight className="size-4" />
          </ButtonLink>
        </div>
      </section>
    </>
  );
}

function SectionTitle({ eyebrow, title, subtitle }: { eyebrow: string; title: string; subtitle?: string }) {
  return (
    <div className="mx-auto max-w-2xl text-center">
      <p className="text-sm font-semibold uppercase tracking-widest text-brand">{eyebrow}</p>
      <h2 className="mt-3 font-display text-3xl font-bold tracking-tight sm:text-4xl">{title}</h2>
      {subtitle && <p className="mt-4 text-muted">{subtitle}</p>}
    </div>
  );
}

function HeroPreview() {
  return (
    <div className="relative mx-auto w-full max-w-md lg:max-w-none" aria-hidden>
      <div className="animate-float rounded-3xl border border-border bg-surface p-5 shadow-2xl shadow-brand/10">
        <div className="flex items-center justify-between">
          <div>
            <p className="text-xs text-muted">Objectif (exemple)</p>
            <p className="font-display text-xl font-bold">10/20 → 15/20</p>
          </div>
          <span className="rounded-full bg-success/12 px-2.5 py-1 text-xs font-semibold text-success">+ régulier</span>
        </div>
        <svg viewBox="0 0 300 90" className="mt-4 w-full">
          <defs>
            <linearGradient id="hero-area" x1="0" x2="0" y1="0" y2="1"><stop stopColor="#5B4CF5" stopOpacity="0.35" /><stop offset="1" stopColor="#5B4CF5" stopOpacity="0" /></linearGradient>
          </defs>
          <path d="M0 75 L40 70 L80 72 L120 58 L160 55 L200 42 L240 38 L300 22 L300 90 L0 90Z" fill="url(#hero-area)" />
          <path d="M0 75 L40 70 L80 72 L120 58 L160 55 L200 42 L240 38 L300 22" fill="none" stroke="#5B4CF5" strokeWidth="3" strokeLinecap="round" />
          <line x1="0" x2="300" y1="20" y2="20" stroke="#13B5D6" strokeDasharray="5 5" />
        </svg>
        <div className="mt-4 grid grid-cols-3 gap-2 text-center">
          {[["Temps / semaine", "3 h 30"], ["Exercices", "42"], ["Série", "6 jours"]].map(([k, v]) => (
            <div key={k} className="rounded-xl bg-surface-2 p-2">
              <p className="text-[10px] text-muted">{k}</p>
              <p className="font-display text-sm font-bold">{v}</p>
            </div>
          ))}
        </div>
      </div>
      <div className="absolute -bottom-8 -left-4 w-64 rounded-2xl border border-border bg-surface p-4 shadow-xl sm:-left-10">
        <p className="flex items-center gap-2 text-xs font-semibold text-brand"><Brain className="size-4" /> Professeur IA</p>
        <p className="mt-2 text-sm">Avant de te donner la méthode : à ton avis, que représente <b>f(2)</b> sur le graphique ?</p>
      </div>
      <div className="absolute -right-2 -top-6 hidden rounded-2xl border border-border bg-surface px-4 py-3 shadow-xl sm:block">
        <p className="flex items-center gap-2 text-sm font-semibold"><Trophy className="size-4 text-warning" /> Badge « Régularité »</p>
      </div>
    </div>
  );
}

function ExampleGoal() {
  return (
    <Card className="p-6">
      <p className="flex items-center gap-2 text-sm font-semibold text-brand"><Target className="size-4" /> Objectif de Léa, 3e (exemple)</p>
      <div className="mt-4 flex items-end gap-6">
        <div><p className="text-xs text-muted">Moyenne déclarée</p><p className="font-display text-3xl font-bold">10/20</p></div>
        <ArrowRight className="mb-2 size-6 text-muted" />
        <div><p className="text-xs text-muted">Objectif visé</p><p className="font-display text-3xl font-bold text-gradient">15/20</p></div>
      </div>
      <p className="mt-4 text-sm text-muted">45 min par jour, priorité aux mathématiques (fonctions, Thalès) et au français (rédaction). Le programme mesure les progrès à l&apos;entraînement ; la moyenne réelle dépend de l&apos;établissement et du travail fourni.</p>
    </Card>
  );
}

function ExamplePlan() {
  const rows = [["Lundi", "15 min Mathématiques · 15 min Français"], ["Mardi", "15 min Anglais · 15 min Histoire-géo"], ["Mercredi", "30 min Mathématiques"], ["Jeudi", "15 min Français · 15 min SVT"], ["Vendredi", "30 min Évaluation d'entraînement"]];
  return (
    <Card className="p-6">
      <p className="flex items-center gap-2 text-sm font-semibold text-brand"><CalendarCheck2 className="size-4" /> Programme personnalisé · 30 min/jour</p>
      <ul className="mt-4 divide-y divide-border">
        {rows.map(([d, t]) => (
          <li key={d} className="flex items-center justify-between gap-3 py-2.5 text-sm">
            <span className="w-24 font-semibold">{d}</span>
            <span className="flex-1 text-right text-muted">{t}</span>
          </li>
        ))}
      </ul>
    </Card>
  );
}

function ExampleAssessment() {
  return (
    <Card className="p-6">
      <div className="flex items-center justify-between">
        <p className="flex items-center gap-2 text-sm font-semibold text-brand"><BookOpenCheck className="size-4" /> Évaluation générée par l&apos;IA</p>
        <span className="flex items-center gap-1 rounded-full bg-surface-2 px-2.5 py-1 font-mono text-xs"><Timer className="size-3.5" /> 14:32</span>
      </div>
      <p className="mt-4 text-sm font-semibold">Question 3 / 10 · 2 points</p>
      <p className="mt-1 text-sm">ABC est un triangle rectangle en A avec AB = 6 cm et AC = 8 cm. Calcule BC.</p>
      <div className="mt-3 rounded-xl border border-border bg-surface-2 px-3 py-2 text-sm text-muted">Ta réponse…</div>
      <p className="mt-3 text-xs text-muted">Note sur 20, analyse des erreurs et conseils à la fin.</p>
    </Card>
  );
}

function ExampleProgress() {
  const bars = [["Mathématiques", 72], ["Français", 58], ["Anglais", 81], ["SVT", 44]] as const;
  return (
    <Card className="p-6">
      <p className="flex items-center gap-2 text-sm font-semibold text-brand"><BarChart3 className="size-4" /> Tableau de progression</p>
      <ul className="mt-4 space-y-3">
        {bars.map(([n, v]) => (
          <li key={n}>
            <div className="flex justify-between text-sm"><span>{n}</span><span className="font-semibold">{v} %</span></div>
            <div className="mt-1 h-2 rounded-full bg-surface-2"><div className="bg-brand-gradient h-2 rounded-full" style={{ width: `${v}%` }} /></div>
          </li>
        ))}
      </ul>
      <p className="mt-3 text-xs text-muted">Indice de maîtrise calculé à partir de tes exercices et évaluations STUDYIA.</p>
    </Card>
  );
}
