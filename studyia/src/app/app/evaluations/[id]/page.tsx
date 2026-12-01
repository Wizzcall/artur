import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { requirePageUser } from "@/server/auth";
import { getResult } from "@/server/services/assessments";
import { getSubject } from "@/server/services/catalog";
import { TakeAssessment } from "./take";

export const metadata: Metadata = { title: "Évaluation" };

export default async function AssessmentPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const { profile } = await requirePageUser();
  const { assessment, attempt } = await getResult(profile.id, id).catch(() => redirect("/app/evaluations"));
  if (attempt?.status === "submitted") redirect(`/app/evaluations/${id}/resultats`);
  const subject = await getSubject(assessment.subject_id);
  return (
    <TakeAssessment
      assessment={{ id: assessment.id, title: assessment.title, duration_minutes: assessment.duration_minutes, questions: assessment.questions, total_points: assessment.total_points, subject: subject.name, demo: assessment.source === "demo" }}
      startedAt={attempt?.started_at ?? null}
    />
  );
}
