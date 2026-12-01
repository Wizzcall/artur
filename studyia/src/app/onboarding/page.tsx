import type { Metadata } from "next";
import { requirePageUser } from "@/server/auth";
import { listLevels, listSubjects } from "@/server/services/catalog";
import { OnboardingWizard } from "./wizard";
import { Logo } from "@/components/brand";
import { ThemeToggle } from "@/components/theme";

export const metadata: Metadata = { title: "Construire mon programme" };

export default async function OnboardingPage() {
  const { profile } = await requirePageUser({ onboarded: false });
  const [levels, subjects] = await Promise.all([listLevels(), listSubjects()]);
  return (
    <div className="hero-glow min-h-dvh">
      <header className="mx-auto flex h-16 max-w-3xl items-center justify-between px-4">
        <Logo href="/" />
        <ThemeToggle />
      </header>
      <main className="mx-auto max-w-3xl px-4 pb-16 pt-4">
        <OnboardingWizard
          levels={levels}
          subjects={subjects.map((s) => ({ id: s.id, name: s.name, cycle: s.cycle, color: s.color, category: s.category }))}
          initial={{ cycle: profile.cycle, levelId: profile.level_id, currentAverage: profile.current_average, targetAverage: profile.target_average, dailyMinutes: profile.daily_minutes, displayName: profile.display_name }}
          alreadyDone={profile.onboarding_completed}
        />
      </main>
    </div>
  );
}
