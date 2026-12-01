export type TableName =
  | "school_levels" | "subjects" | "curriculum_topics" | "curriculum_units"
  | "profiles" | "learning_goals" | "study_plans" | "study_sessions"
  | "exercises" | "exercise_solutions" | "exercise_attempts"
  | "assessments" | "assessment_answer_keys" | "assessment_attempts"
  | "subscription_plans" | "subscriptions" | "usage_events" | "user_progress"
  | "reports" | "revision_sheets" | "audit_logs" | "stripe_events";

export interface Filter {
  eq?: Record<string, unknown>;
  neq?: Record<string, unknown>;
  in?: Record<string, readonly unknown[]>;
  gte?: Record<string, string | number>;
  lt?: Record<string, string | number>;
  isNull?: string[];
  ilike?: Record<string, string>; // recherche « contient », insensible à la casse
}

export interface SelectOptions {
  filter?: Filter;
  order?: { column: string; ascending?: boolean }[];
  limit?: number;
  offset?: number;
}

/**
 * Accès aux tables. Deux portées :
 *  - user  : requêtes soumises aux politiques RLS de l'utilisateur connecté (Supabase) ;
 *  - service : accès privilégié côté serveur (webhooks, administration, tables secrètes).
 */
export interface Db {
  select<T>(table: TableName, opts?: SelectOptions): Promise<T[]>;
  selectOne<T>(table: TableName, filter: Filter): Promise<T | null>;
  count(table: TableName, filter?: Filter): Promise<number>;
  insert<T>(table: TableName, rows: Partial<T> | Partial<T>[]): Promise<T[]>;
  upsert<T>(table: TableName, rows: Partial<T> | Partial<T>[], onConflict: string): Promise<T[]>;
  update<T>(table: TableName, filter: Filter, patch: Partial<T>): Promise<T[]>;
  delete(table: TableName, filter: Filter): Promise<void>;
}

export class DbError extends Error {
  constructor(message: string, public cause?: unknown) {
    super(message);
  }
}
