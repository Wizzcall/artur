import "server-only";
import type { Profile } from "@/lib/types";
import { getChosenSubjects } from "./learner";
import { listTopicsForSubjects } from "./catalog";

/** Matières choisies + chapitres correspondants, pour les sélecteurs des pages. */
export async function pickerData(profile: Profile) {
  const subjects = await getChosenSubjects(profile.id);
  const topics = await listTopicsForSubjects(subjects.map((s) => s.id), profile.level_id);
  return {
    subjects: subjects.map((s) => ({ id: s.id, name: s.name })),
    topics: topics.map((t) => ({ id: t.id, subject_id: t.subject_id, title: t.title, verification_status: t.verification_status })),
  };
}
