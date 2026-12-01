import { z } from "zod";
import { adminRoute, parseBody } from "@/server/api";
import { updatePlan } from "@/server/services/admin";

const schema = z.object({
  name: z.string().trim().min(2).max(40).optional(),
  tagline: z.string().trim().max(120).optional(),
  price_cents: z.number().int().min(0).max(100_000).optional(),
  monthly_ai_quota: z.number().int().min(0).max(1_000_000).optional(),
  stripe_price_id: z.string().trim().regex(/^price_[A-Za-z0-9]+$/, "Identifiant de prix Stripe invalide (price_…).").nullable().optional(),
  is_active: z.boolean().optional(),
  features: z.object({
    custom_assessments: z.boolean(), deep_correction: z.boolean(), revision_sheets: z.boolean(), adaptive_plan: z.boolean(),
    detailed_analysis: z.boolean(), advanced_tracking: z.boolean(), ai_session_objectives: z.boolean(),
    max_exercises_per_request: z.number().int().min(1).max(15), max_assessment_questions: z.number().int().min(3).max(30),
  }).partial().optional(),
});

export const PATCH = adminRoute(async (req, { profile }, params) => {
  const id = z.enum(["free", "standard", "expert", "maximum"]).parse(params.id);
  return { plan: await updatePlan(profile, id, await parseBody(req, schema)) };
});
