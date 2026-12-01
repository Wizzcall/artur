import "server-only";
import { serviceDb } from "@/server/db";
import type { AuditLog, CurriculumTopic, CurriculumUnit, Exercise, PlanFeatures, PlanId, Profile, Report, SchoolLevel, Subject, Subscription, SubscriptionPlan, UsageEvent } from "@/lib/types";
import { errors } from "@/server/api";
import { monthStart } from "./subscriptions";
import { backendKind } from "@/lib/env";
import { supabaseServiceClient } from "@/server/db/supabase-clients";

/** Toutes les fonctions de ce module supposent un appelant administrateur vérifié (adminRoute / requirePageAdmin). */

export async function audit(actorId: string, action: string, target: string | null, details?: Record<string, unknown>) {
  try {
    await serviceDb().insert<AuditLog>("audit_logs", { actor_id: actorId, action, target, details: details ?? null });
  } catch (e) {
    console.error("[audit] écriture impossible", e);
  }
}

export type GlobalStats = Awaited<ReturnType<typeof computeGlobalStats>>;

/** Sur Supabase, les agrégats sont calculés en SQL (fonction admin_global_stats) pour tenir la charge. */
export async function globalStats(): Promise<GlobalStats> {
  if (backendKind() === "supabase") {
    const { data, error } = await supabaseServiceClient().rpc("admin_global_stats");
    if (error) throw error;
    return data as GlobalStats;
  }
  return computeGlobalStats();
}

async function computeGlobalStats() {
  const db = serviceDb();
  const since7 = new Date(Date.now() - 7 * 86400_000).toISOString();
  const since30 = new Date(Date.now() - 30 * 86400_000).toISOString();
  const [users, onboarded, newUsers7, subs, plans, usageMonth, exercises, exAttempts7, assessments, openReports, disabled] = await Promise.all([
    db.count("profiles"),
    db.count("profiles", { eq: { onboarding_completed: true } }),
    db.count("profiles", { gte: { created_at: since7 } }),
    db.select<Subscription>("subscriptions", { filter: { in: { status: ["active", "trialing", "past_due"] } } }),
    db.select<SubscriptionPlan>("subscription_plans", { order: [{ column: "sort_order" }] }),
    db.select<UsageEvent>("usage_events", { filter: { gte: { created_at: monthStart() } } }),
    db.count("exercises"),
    db.count("exercise_attempts", { gte: { created_at: since7 } }),
    db.count("assessment_attempts", { eq: { status: "submitted" } }),
    db.count("reports", { eq: { status: "open" } }),
    db.count("profiles", { eq: { is_disabled: true } }),
  ]);
  const byPlan = plans.map((p) => {
    const list = subs.filter((s) => s.plan_id === p.id);
    return { id: p.id, name: p.name, count: p.id === "free" ? users - subs.filter((s) => s.plan_id !== "free").length : list.length, price_cents: p.price_cents, demo: list.filter((s) => s.provider === "demo").length };
  });
  const mrrCents = subs.filter((s) => s.provider === "stripe" && s.plan_id !== "free").reduce((a, s) => a + (plans.find((p) => p.id === s.plan_id)?.price_cents ?? 0), 0);
  const usageByKind: Record<string, number> = {};
  usageMonth.forEach((u) => (usageByKind[u.kind] = (usageByKind[u.kind] ?? 0) + u.units));
  // Inscriptions sur 30 jours
  const recentProfiles = await db.select<Profile>("profiles", { filter: { gte: { created_at: since30 } } });
  const signups: { date: string; count: number }[] = [];
  for (let i = 29; i >= 0; i--) {
    const d = new Date(Date.now() - i * 86400_000).toISOString().slice(0, 10);
    signups.push({ date: d, count: recentProfiles.filter((p) => p.created_at.slice(0, 10) === d).length });
  }
  const activeUsers30 = new Set(usageMonth.map((u) => u.user_id)).size;
  return {
    users, onboarded, newUsers7, disabled, byPlan, mrrCents, usageUnitsMonth: usageMonth.reduce((a, u) => a + u.units, 0),
    usageByKind, exercises, exAttempts7, assessments, openReports, signups, activeUsersMonth: activeUsers30,
  };
}

export async function listUsers(opts: { q?: string; page?: number; pageSize?: number }) {
  const db = serviceDb();
  const pageSize = Math.min(100, opts.pageSize ?? 25);
  const page = Math.max(1, opts.page ?? 1);
  const filter = opts.q ? { ilike: { email: opts.q } } : undefined;
  const [rows, total] = await Promise.all([
    db.select<Profile>("profiles", { filter, order: [{ column: "created_at", ascending: false }], limit: pageSize, offset: (page - 1) * pageSize }),
    db.count("profiles", filter),
  ]);
  const subs = rows.length ? await db.select<Subscription>("subscriptions", { filter: { in: { user_id: rows.map((r) => r.id) } } }) : [];
  return { total, page, pageSize, users: rows.map((r) => ({ ...r, subscription: subs.find((s) => s.user_id === r.id) ?? null })) };
}

export async function setUserDisabled(actor: Profile, userId: string, disabled: boolean) {
  if (actor.id === userId) throw errors.badRequest("Tu ne peux pas désactiver ton propre compte.");
  const [row] = await serviceDb().update<Profile>("profiles", { eq: { id: userId } }, { is_disabled: disabled, updated_at: new Date().toISOString() });
  if (!row) throw errors.notFound("Utilisateur introuvable.");
  await audit(actor.id, disabled ? "user.disable" : "user.enable", userId);
  return row;
}

export async function setUserRole(actor: Profile, userId: string, role: "student" | "admin") {
  if (actor.id === userId) throw errors.badRequest("Tu ne peux pas modifier ton propre rôle.");
  const [row] = await serviceDb().update<Profile>("profiles", { eq: { id: userId } }, { role, updated_at: new Date().toISOString() });
  if (!row) throw errors.notFound("Utilisateur introuvable.");
  await audit(actor.id, "user.role", userId, { role });
  return row;
}

export async function listSubscriptions() {
  const db = serviceDb();
  const subs = await db.select<Subscription>("subscriptions", { filter: { neq: { plan_id: "free" } }, order: [{ column: "updated_at", ascending: false }], limit: 200 });
  const profiles = subs.length ? await db.select<Profile>("profiles", { filter: { in: { id: subs.map((s) => s.user_id) } } }) : [];
  return subs.map((s) => ({ ...s, email: profiles.find((p) => p.id === s.user_id)?.email ?? null }));
}

export async function updatePlan(actor: Profile, id: PlanId, patch: { name?: string; tagline?: string; price_cents?: number; monthly_ai_quota?: number; stripe_price_id?: string | null; is_active?: boolean; features?: Partial<PlanFeatures> }) {
  const db = serviceDb();
  const plan = await db.selectOne<SubscriptionPlan>("subscription_plans", { eq: { id } });
  if (!plan) throw errors.notFound("Formule introuvable.");
  if (id === "free" && patch.price_cents) throw errors.badRequest("La formule Découverte reste gratuite.");
  const [row] = await db.update<SubscriptionPlan>("subscription_plans", { eq: { id } }, {
    ...patch,
    features: patch.features ? { ...plan.features, ...patch.features } : plan.features,
    updated_at: new Date().toISOString(),
  });
  await audit(actor.id, "plan.update", id, patch as Record<string, unknown>);
  return row;
}

// ---------- Catalogue pédagogique ----------

export async function upsertLevel(actor: Profile, level: SchoolLevel) {
  const [row] = await serviceDb().upsert<SchoolLevel>("school_levels", level, "id");
  await audit(actor.id, "level.upsert", level.id);
  return row;
}

export async function createSubject(actor: Profile, s: Omit<Subject, "id">) {
  const [row] = await serviceDb().insert<Subject>("subjects", s);
  await audit(actor.id, "subject.create", row.id, { name: s.name });
  return row;
}

export async function updateSubject(actor: Profile, id: string, patch: Partial<Subject>) {
  const [row] = await serviceDb().update<Subject>("subjects", { eq: { id } }, patch);
  if (!row) throw errors.notFound();
  await audit(actor.id, "subject.update", id, patch as Record<string, unknown>);
  return row;
}

export async function createTopic(actor: Profile, t: Pick<CurriculumTopic, "subject_id" | "level_id" | "parent_id" | "title" | "description" | "source">) {
  const db = serviceDb();
  const order = await db.count("curriculum_topics", { eq: { subject_id: t.subject_id } });
  const [row] = await db.insert<CurriculumTopic>("curriculum_topics", { ...t, sort_order: order + 1, verification_status: "unverified", verified_at: null });
  await audit(actor.id, "topic.create", row.id, { title: t.title });
  return row;
}

export async function updateTopic(actor: Profile, id: string, patch: Partial<CurriculumTopic>) {
  const update: Partial<CurriculumTopic> = { ...patch };
  if (patch.verification_status === "verified") update.verified_at = new Date().toISOString();
  if (patch.verification_status && patch.verification_status !== "verified") update.verified_at = null;
  const [row] = await serviceDb().update<CurriculumTopic>("curriculum_topics", { eq: { id } }, update);
  if (!row) throw errors.notFound();
  await audit(actor.id, "topic.update", id, patch as Record<string, unknown>);
  return row;
}

export async function deleteTopic(actor: Profile, id: string) {
  await serviceDb().delete("curriculum_units", { eq: { topic_id: id } });
  await serviceDb().delete("curriculum_topics", { eq: { id } });
  await audit(actor.id, "topic.delete", id);
}

export async function createUnit(actor: Profile, u: Pick<CurriculumUnit, "topic_id" | "kind" | "title" | "content">) {
  const db = serviceDb();
  const order = await db.count("curriculum_units", { eq: { topic_id: u.topic_id } });
  const [row] = await db.insert<CurriculumUnit>("curriculum_units", { ...u, sort_order: order + 1, verification_status: "unverified" });
  await audit(actor.id, "unit.create", row.id, { title: u.title });
  return row;
}

export async function updateUnit(actor: Profile, id: string, patch: Partial<CurriculumUnit>) {
  const [row] = await serviceDb().update<CurriculumUnit>("curriculum_units", { eq: { id } }, patch);
  if (!row) throw errors.notFound();
  await audit(actor.id, "unit.update", id, patch as Record<string, unknown>);
  return row;
}

export async function deleteUnit(actor: Profile, id: string) {
  await serviceDb().delete("curriculum_units", { eq: { id } });
  await audit(actor.id, "unit.delete", id);
}

/** Exercice de banque rédigé par un administrateur (non vérifié tant qu'il n'est pas validé). */
export async function createBankExercise(actor: Profile, e: { subject_id: string; topic_id: string | null; level_id: string | null; difficulty: 1 | 2 | 3; skill: string; statement: string; answer_type: Exercise["answer_type"]; choices: string[] | null; points: number; expected_answer: string; accepted_answers: string[]; hints: string[]; solution: string }) {
  const db = serviceDb();
  const { expected_answer, accepted_answers, hints, solution, ...pub } = e;
  const [row] = await db.insert<Exercise>("exercises", { ...pub, user_id: null, hint_count: hints.length, hints_revealed: 0, source: "admin", verification_status: "unverified" });
  await db.insert("exercise_solutions", { exercise_id: row.id, expected_answer, accepted_answers, hints, solution });
  await audit(actor.id, "exercise.create", row.id);
  return row;
}

export async function listBankExercises(subjectId?: string) {
  return serviceDb().select<Exercise>("exercises", { filter: { isNull: ["user_id"], ...(subjectId ? { eq: { subject_id: subjectId } } : {}) }, order: [{ column: "created_at", ascending: false }], limit: 100 });
}

export async function setExerciseVerification(actor: Profile, id: string, status: Exercise["verification_status"]) {
  const [row] = await serviceDb().update<Exercise>("exercises", { eq: { id } }, { verification_status: status });
  if (!row) throw errors.notFound();
  await audit(actor.id, "exercise.verify", id, { status });
  return row;
}

// ---------- Signalements ----------

export async function listReports(status?: Report["status"]) {
  const db = serviceDb();
  const reports = await db.select<Report>("reports", { filter: status ? { eq: { status } } : undefined, order: [{ column: "created_at", ascending: false }], limit: 200 });
  const profiles = reports.length ? await db.select<Profile>("profiles", { filter: { in: { id: [...new Set(reports.map((r) => r.user_id))] } } }) : [];
  return reports.map((r) => ({ ...r, email: profiles.find((p) => p.id === r.user_id)?.email ?? null }));
}

export async function resolveReport(actor: Profile, id: string, status: "resolved" | "dismissed" | "open", note: string | null) {
  const [row] = await serviceDb().update<Report>("reports", { eq: { id } }, { status, admin_note: note, resolved_at: status === "open" ? null : new Date().toISOString() });
  if (!row) throw errors.notFound();
  await audit(actor.id, "report.update", id, { status });
  return row;
}

export async function listAudit(limit = 100) {
  return serviceDb().select<AuditLog>("audit_logs", { order: [{ column: "created_at", ascending: false }], limit });
}
