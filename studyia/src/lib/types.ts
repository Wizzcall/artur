// Types de domaine partagés (miroir des tables PostgreSQL de supabase/migrations).

export type Cycle = "college" | "lycee" | "universite";
export type Role = "student" | "admin";
export type VerificationStatus = "unverified" | "verified" | "needs_review";
export type PlanId = "free" | "standard" | "expert" | "maximum";

export interface SchoolLevel {
  id: string;
  cycle: Cycle;
  label: string;
  sort_order: number;
  is_active: boolean;
}

export interface Subject {
  id: string;
  slug: string;
  cycle: Cycle;
  name: string;
  category: string;
  color: string;
  sort_order: number;
  is_active: boolean;
}

export interface CurriculumTopic {
  id: string;
  subject_id: string;
  level_id: string | null;
  parent_id: string | null;
  title: string;
  description: string | null;
  sort_order: number;
  verification_status: VerificationStatus;
  verified_at: string | null;
  source: string | null;
  created_at: string;
}

export type UnitKind = "subchapter" | "lesson" | "skill";
export interface CurriculumUnit {
  id: string;
  topic_id: string;
  kind: UnitKind;
  title: string;
  content: string | null;
  sort_order: number;
  verification_status: VerificationStatus;
  created_at: string;
}

export interface Profile {
  id: string;
  email: string | null;
  display_name: string | null;
  role: Role;
  cycle: Cycle | null;
  level_id: string | null;
  current_average: number | null;
  target_average: number | null;
  daily_minutes: number | null;
  study_days: number[];
  onboarding_completed: boolean;
  is_disabled: boolean;
  created_at: string;
  updated_at: string;
}

export interface LearningGoal {
  id: string;
  user_id: string;
  kind: "subject" | "difficulty";
  subject_id: string;
  topic_id: string | null;
  created_at: string;
}

export interface StudyPlan {
  id: string;
  user_id: string;
  status: "active" | "archived";
  summary: PlanSummary;
  generated_by: "algorithm" | "adaptive" | "manual";
  created_at: string;
}

export interface PlanSummary {
  headline: string;
  current_average: number | null;
  target_average: number | null;
  daily_minutes: number;
  weekly_minutes: number;
  rationale: string[];
}

export type SessionActivity = "lesson" | "exercises" | "review" | "assessment";
export interface StudySession {
  id: string;
  plan_id: string;
  user_id: string;
  day_of_week: number; // 1 = lundi ... 7 = dimanche
  subject_id: string | null;
  topic_id: string | null;
  minutes: number;
  activity: SessionActivity;
  objective: string | null;
  status: "planned" | "done" | "skipped";
  completed_at: string | null;
  sort_order: number;
  created_at: string;
}

export type AnswerType = "number" | "text" | "choice" | "open";

export interface Exercise {
  id: string;
  user_id: string | null;
  subject_id: string;
  topic_id: string | null;
  level_id: string | null;
  difficulty: 1 | 2 | 3;
  skill: string;
  statement: string;
  answer_type: AnswerType;
  choices: string[] | null;
  points: number;
  hint_count: number;
  hints_revealed: number;
  source: "ai" | "demo" | "admin";
  verification_status: VerificationStatus;
  created_at: string;
}

/** Partie secrète : jamais envoyée au navigateur avant la correction. */
export interface ExerciseSolution {
  exercise_id: string;
  expected_answer: string;
  accepted_answers: string[];
  hints: string[];
  solution: string;
}

export interface ExerciseAttempt {
  id: string;
  exercise_id: string;
  user_id: string;
  answer: string;
  is_correct: boolean | null;
  score: number;
  hints_used: number;
  feedback: { summary: string; errors?: string[]; advice?: string; graded_by: "auto" | "ai" | "demo" };
  created_at: string;
}

export interface AssessmentQuestion {
  id: string;
  statement: string;
  answer_type: AnswerType;
  choices: string[] | null;
  points: number;
  skill: string;
}

export interface AssessmentAnswerKey {
  question_id: string;
  expected_answer: string;
  accepted_answers: string[];
  solution: string;
}

export interface Assessment {
  id: string;
  user_id: string;
  subject_id: string;
  topic_id: string | null;
  title: string;
  difficulty: 1 | 2 | 3;
  duration_minutes: number;
  questions: AssessmentQuestion[];
  total_points: number;
  source: "ai" | "demo";
  created_at: string;
}

export interface QuestionResult {
  question_id: string;
  answer: string;
  points_earned: number;
  points: number;
  is_correct: boolean;
  feedback: string;
  solution: string;
}

export interface AssessmentAttempt {
  id: string;
  assessment_id: string;
  user_id: string;
  status: "in_progress" | "submitted";
  started_at: string;
  submitted_at: string | null;
  answers: Record<string, string>;
  results: QuestionResult[] | null;
  points_earned: number | null;
  score_20: number | null;
  analysis: AssessmentAnalysis | null;
  created_at: string;
}

export interface AssessmentAnalysis {
  summary: string;
  strengths: string[];
  weaknesses: string[];
  advice: string[];
  time_used_seconds: number;
  over_time: boolean;
}

export interface PlanFeatures {
  tutor: boolean;
  exercises: boolean;
  study_plan: boolean;
  dashboard: boolean;
  custom_assessments: boolean;
  deep_correction: boolean;
  revision_sheets: boolean;
  adaptive_plan: boolean;
  detailed_analysis: boolean;
  advanced_tracking: boolean;
  ai_session_objectives: boolean;
  max_exercises_per_request: number;
  max_assessment_questions: number;
}

export interface SubscriptionPlan {
  id: PlanId;
  name: string;
  tagline: string;
  price_cents: number;
  currency: string;
  monthly_ai_quota: number;
  features: PlanFeatures;
  highlights: string[];
  stripe_price_id: string | null;
  is_active: boolean;
  sort_order: number;
  updated_at: string;
}

export type SubscriptionStatus = "active" | "trialing" | "past_due" | "canceled" | "incomplete";
export interface Subscription {
  id: string;
  user_id: string;
  plan_id: PlanId;
  status: SubscriptionStatus;
  provider: "free" | "stripe" | "demo";
  stripe_customer_id: string | null;
  stripe_subscription_id: string | null;
  current_period_start: string | null;
  current_period_end: string | null;
  cancel_at_period_end: boolean;
  created_at: string;
  updated_at: string;
}

export type UsageKind =
  | "tutor"
  | "exercise_generation"
  | "open_correction"
  | "assessment_generation"
  | "assessment_analysis"
  | "revision_sheet"
  | "plan_objectives";

export interface UsageEvent {
  id: string;
  user_id: string;
  kind: UsageKind;
  units: number;
  created_at: string;
}

export interface UserProgress {
  id: string;
  user_id: string;
  subject_id: string;
  topic_id: string | null;
  mastery: number;
  attempts_count: number;
  correct_count: number;
  minutes_spent: number;
  updated_at: string;
}

export interface Report {
  id: string;
  user_id: string;
  target_type: "exercise" | "tutor_message" | "assessment" | "content" | "other";
  target_id: string | null;
  reason: string;
  excerpt: string | null;
  status: "open" | "resolved" | "dismissed";
  admin_note: string | null;
  created_at: string;
  resolved_at: string | null;
}

export interface RevisionSheet {
  id: string;
  user_id: string;
  subject_id: string;
  topic_id: string | null;
  title: string;
  content: RevisionSheetContent;
  created_at: string;
}

export interface RevisionSheetContent {
  summary: string;
  key_points: string[];
  definitions: { term: string; definition: string }[];
  worked_example: string;
  pitfalls: string[];
  quick_quiz: { question: string; answer: string }[];
}

export interface AuditLog {
  id: string;
  actor_id: string;
  action: string;
  target: string | null;
  details: Record<string, unknown> | null;
  created_at: string;
}
