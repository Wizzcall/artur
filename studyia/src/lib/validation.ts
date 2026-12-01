import { z } from "zod";

export const emailSchema = z.email("Adresse e-mail invalide.").max(254).transform((s) => s.trim().toLowerCase());

export const passwordSchema = z
  .string()
  .min(8, "Au moins 8 caractères.")
  .max(128)
  .regex(/[a-zA-Z]/, "Au moins une lettre.")
  .regex(/[0-9]/, "Au moins un chiffre.");

export const signUpSchema = z.object({
  email: emailSchema,
  password: passwordSchema,
  acceptTerms: z.literal(true, "Tu dois accepter les conditions et la politique de confidentialité."),
  ageConfirmation: z.literal(true, "Confirmation requise (15 ans ou plus, ou accord d'un représentant légal)."),
});

export const signInSchema = z.object({ email: emailSchema, password: z.string().min(1).max(128) });

const average = z.number().min(0).max(20).multipleOf(0.5).nullable();

export const onboardingSchema = z.object({
  cycle: z.enum(["college", "lycee", "universite"]),
  levelId: z.string().min(1).max(64),
  currentAverage: average,
  targetAverage: z.number().min(0).max(20).multipleOf(0.5),
  dailyMinutes: z.union([z.literal(15), z.literal(30), z.literal(45), z.literal(60), z.literal(90), z.literal(120)]),
  subjectIds: z.array(z.uuid()).min(1, "Choisis au moins une matière.").max(20),
  difficultyTopicIds: z.array(z.uuid()).max(40),
  displayName: z.string().trim().max(40).optional().nullable(),
});
export type OnboardingInput = z.infer<typeof onboardingSchema>;

export const profileUpdateSchema = z.object({
  displayName: z.string().trim().max(40).nullable().optional(),
  currentAverage: average.optional(),
  targetAverage: z.number().min(0).max(20).multipleOf(0.5).optional(),
  dailyMinutes: z.union([z.literal(15), z.literal(30), z.literal(45), z.literal(60), z.literal(90), z.literal(120)]).optional(),
  studyDays: z.array(z.number().int().min(1).max(7)).min(1).max(7).optional(),
});

export const exerciseRequestSchema = z.object({
  subjectId: z.uuid(),
  topicId: z.uuid(),
  difficulty: z.union([z.literal(1), z.literal(2), z.literal(3)]),
  count: z.number().int().min(1).max(15),
});

export const answerSchema = z.object({ answer: z.string().max(6000) });

export const assessmentRequestSchema = z.object({
  subjectId: z.uuid(),
  topicId: z.uuid(),
  difficulty: z.union([z.literal(1), z.literal(2), z.literal(3)]),
  durationMinutes: z.number().int().min(5).max(180),
  questionCount: z.number().int().min(3).max(30),
});

export const assessmentSubmitSchema = z.object({
  answers: z.record(z.string().max(64), z.string().max(6000)),
});

export const tutorRequestSchema = z.object({
  messages: z
    .array(z.object({ role: z.enum(["user", "assistant"]), content: z.string().min(1).max(4000) }))
    .min(1)
    .max(30)
    .refine((m) => m[m.length - 1].role === "user", "Le dernier message doit venir de l'élève."),
  integrityMode: z.boolean().default(false),
  subjectId: z.uuid().nullable().optional(),
});

export const reportSchema = z.object({
  targetType: z.enum(["exercise", "tutor_message", "assessment", "content", "other"]),
  targetId: z.string().max(64).nullable().optional(),
  reason: z.string().trim().min(5, "Décris le problème en quelques mots.").max(1000),
  excerpt: z.string().max(2000).nullable().optional(),
});

export const sheetRequestSchema = z.object({ subjectId: z.uuid(), topicId: z.uuid() });

export const sessionPatchSchema = z.object({
  status: z.enum(["planned", "done", "skipped"]).optional(),
  minutes: z.number().int().min(5).max(240).optional(),
  day_of_week: z.number().int().min(1).max(7).optional(),
  subject_id: z.uuid().nullable().optional(),
  topic_id: z.uuid().nullable().optional(),
  activity: z.enum(["lesson", "exercises", "review", "assessment"]).optional(),
});

export const sessionCreateSchema = z.object({
  day_of_week: z.number().int().min(1).max(7),
  subject_id: z.uuid().nullable(),
  topic_id: z.uuid().nullable().default(null),
  minutes: z.number().int().min(5).max(240),
  activity: z.enum(["lesson", "exercises", "review", "assessment"]),
});
