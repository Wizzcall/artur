import type { Metadata } from "next";
import { requirePageUser } from "@/server/auth";
import { getChosenSubjects } from "@/server/services/learner";
import { getLevel } from "@/server/services/catalog";
import { aiStatus } from "@/server/ai/providers";
import { TutorChat } from "./tutor-chat";

export const metadata: Metadata = { title: "Professeur IA" };

export default async function TutorPage() {
  const { profile } = await requirePageUser();
  const [subjects, level] = await Promise.all([getChosenSubjects(profile.id), profile.level_id ? getLevel(profile.level_id) : null]);
  return <TutorChat subjects={subjects.map((s) => ({ id: s.id, name: s.name }))} levelLabel={level?.label ?? ""} demo={aiStatus().demo} />;
}
