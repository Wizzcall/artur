import type { Metadata } from "next";
import { requirePageUser } from "@/server/auth";
import { listExercises } from "@/server/services/exercises";
import { getEntitlements } from "@/server/services/subscriptions";
import { pickerData } from "@/server/services/page-data";
import { getLevel } from "@/server/services/catalog";
import { PageHeader } from "@/components/ui";
import { ExerciseWorkspace } from "./workspace";

export const metadata: Metadata = { title: "Exercices" };

export default async function ExercisesPage() {
  const { profile } = await requirePageUser();
  const [picker, exercises, ent, level] = await Promise.all([pickerData(profile), listExercises(profile.id, { limit: 20 }), getEntitlements(profile.id), profile.level_id ? getLevel(profile.level_id) : null]);
  return (
    <>
      <PageHeader title="Générateur d'exercices" subtitle={`Des exercices originaux adaptés à ta classe${level ? ` de ${level.label}` : ""}, avec indices progressifs et correction détaillée.`} />
      <ExerciseWorkspace {...picker} initial={exercises} maxCount={ent.features.max_exercises_per_request} levelLabel={level?.label ?? ""} />
    </>
  );
}
