import { z } from "zod";

/** Schémas de validation : toute réponse d'un modèle est vérifiée AVANT d'être stockée ou affichée. */

const answerType = z.enum(["number", "text", "choice", "open"]);

const generatedItem = z
  .object({
    statement: z.string().min(5).max(3000),
    skill: z.string().min(2).max(200),
    answer_type: answerType,
    choices: z.array(z.string().min(1).max(300)).min(2).max(6).nullable().optional(),
    expected_answer: z.string().min(1).max(3000),
    accepted_answers: z.array(z.string().max(300)).max(10).default([]),
    solution: z.string().min(5).max(6000),
    points: z.coerce.number().int().min(1).max(10).default(2),
  })
  .refine((e) => e.answer_type !== "choice" || (e.choices && e.choices.includes(e.expected_answer)), {
    message: "Pour un QCM, la bonne réponse doit figurer parmi les choix.",
  });

export const ExerciseSetSchema = z.object({
  exercises: z
    .array(
      z.intersection(
        generatedItem,
        z.object({
          difficulty: z.coerce.number().int().min(1).max(3),
          hints: z.array(z.string().min(3).max(1000)).min(1).max(3),
        }),
      ),
    )
    .min(1)
    .max(30),
});
export type GeneratedExercise = z.infer<typeof ExerciseSetSchema>["exercises"][number];

export const AssessmentSchema = z.object({
  title: z.string().min(3).max(200),
  questions: z.array(generatedItem).min(1).max(40),
});
export type GeneratedAssessment = z.infer<typeof AssessmentSchema>;

export const GradeSchema = z.object({
  is_correct: z.boolean(),
  score_ratio: z.coerce.number().min(0).max(1),
  summary: z.string().min(3).max(3000),
  errors: z.array(z.string().max(1000)).max(10).default([]),
  advice: z.string().max(2000).default(""),
});
export type GradeResult = z.infer<typeof GradeSchema>;

export const AnalysisSchema = z.object({
  summary: z.string().min(3).max(3000),
  strengths: z.array(z.string().max(500)).max(8).default([]),
  weaknesses: z.array(z.string().max(500)).max(8).default([]),
  advice: z.array(z.string().max(800)).max(8).default([]),
});
export type AnalysisResult = z.infer<typeof AnalysisSchema>;

export const RevisionSheetSchema = z.object({
  title: z.string().min(3).max(200),
  summary: z.string().min(10).max(4000),
  key_points: z.array(z.string().max(800)).min(1).max(15),
  definitions: z.array(z.object({ term: z.string().max(200), definition: z.string().max(1000) })).max(15).default([]),
  worked_example: z.string().max(4000).default(""),
  pitfalls: z.array(z.string().max(800)).max(10).default([]),
  quick_quiz: z.array(z.object({ question: z.string().max(800), answer: z.string().max(800) })).max(10).default([]),
});
export type RevisionSheetResult = z.infer<typeof RevisionSheetSchema>;

export const ObjectivesSchema = z.object({
  objectives: z.array(z.object({ index: z.coerce.number().int().min(0), objective: z.string().min(3).max(400) })).max(60),
});

export const TutorReplySchema = z.string().min(1).max(12000);

/** Extrait le premier objet JSON d'un texte (le modèle peut entourer le JSON de ```json). */
export function extractJson(text: string): unknown {
  const fenced = text.match(/```(?:json)?\s*([\s\S]*?)```/i);
  const candidate = fenced ? fenced[1] : text;
  const start = candidate.indexOf("{");
  const end = candidate.lastIndexOf("}");
  if (start === -1 || end <= start) throw new Error("Aucun objet JSON dans la réponse du modèle.");
  return JSON.parse(candidate.slice(start, end + 1));
}
