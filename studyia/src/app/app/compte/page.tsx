import type { Metadata } from "next";
import { requirePageUser } from "@/server/auth";
import { getLevel } from "@/server/services/catalog";
import { getChosenSubjects } from "@/server/services/learner";
import { backendKind } from "@/lib/env";
import { PageHeader } from "@/components/ui";
import { AccountForms } from "./account-forms";

export const metadata: Metadata = { title: "Mon compte" };

export default async function AccountPage() {
  const { profile, user } = await requirePageUser();
  const [level, subjects] = await Promise.all([profile.level_id ? getLevel(profile.level_id) : null, getChosenSubjects(profile.id)]);
  return (
    <>
      <PageHeader title="Mon compte" subtitle="Tes informations, tes objectifs et tes données personnelles." />
      <AccountForms
        email={user.email}
        profile={{ displayName: profile.display_name ?? "", currentAverage: profile.current_average, targetAverage: profile.target_average ?? 12 }}
        levelLabel={level?.label ?? "—"}
        subjects={subjects.map((s) => s.name)}
        canChangePassword={backendKind() === "supabase"}
      />
    </>
  );
}
