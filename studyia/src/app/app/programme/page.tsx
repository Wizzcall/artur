import type { Metadata } from "next";
import { requirePageUser } from "@/server/auth";
import { getActivePlan } from "@/server/services/study-plan";
import { getEntitlements } from "@/server/services/subscriptions";
import { pickerData } from "@/server/services/page-data";
import { PageHeader } from "@/components/ui";
import { PlanEditor } from "./plan-editor";

export const metadata: Metadata = { title: "Mon programme" };

export default async function ProgrammePage() {
  const { profile } = await requirePageUser();
  const [active, ent, picker] = await Promise.all([getActivePlan(profile.id), getEntitlements(profile.id), pickerData(profile)]);
  return (
    <>
      <PageHeader title="Mon programme de travail" subtitle={active?.plan.summary.headline ?? "Ton planning hebdomadaire personnalisé"} />
      <PlanEditor
        plan={active?.plan ?? null}
        sessions={active?.sessions ?? []}
        {...picker}
        features={{ adaptive: ent.features.adaptive_plan, objectives: ent.features.ai_session_objectives }}
        settings={{ dailyMinutes: profile.daily_minutes ?? 30, studyDays: profile.study_days ?? [1, 2, 3, 4, 5, 6] }}
      />
    </>
  );
}
