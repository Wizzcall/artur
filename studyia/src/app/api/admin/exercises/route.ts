import { z } from "zod";
import { adminRoute, parseBody } from "@/server/api";
import { createBankExercise } from "@/server/services/admin";

const schema = z
  .object({
    subject_id: z.uuid(),
    topic_id: z.uuid().nullable(),
    level_id: z.string().max(64).nullable(),
    difficulty: z.union([z.literal(1), z.literal(2), z.literal(3)]),
    skill: z.string().trim().min(2).max(200),
    statement: z.string().trim().min(5).max(3000),
    answer_type: z.enum(["number", "text", "choice", "open"]),
    choices: z.array(z.string().trim().min(1).max(300)).min(2).max(6).nullable(),
    points: z.number().int().min(1).max(10),
    expected_answer: z.string().trim().min(1).max(3000),
    accepted_answers: z.array(z.string().max(300)).max(10).default([]),
    hints: z.array(z.string().trim().min(3).max(1000)).min(1).max(3),
    solution: z.string().trim().min(5).max(6000),
  })
  .refine((e) => e.answer_type !== "choice" || (e.choices && e.choices.includes(e.expected_answer)), "Pour un QCM, la réponse doit figurer parmi les choix.");

export const POST = adminRoute(async (req, { profile }) => ({ exercise: await createBankExercise(profile, await parseBody(req, schema)) }));
