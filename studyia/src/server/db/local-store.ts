import "server-only";
import fs from "node:fs";
import path from "node:path";
import { randomUUID } from "node:crypto";
import type { Db, Filter, SelectOptions, TableName } from "./types";
import { DbError } from "./types";
import { buildSeedCatalog } from "@/server/seed/catalog";
import { DEFAULT_PLANS, planHighlights } from "@/lib/plans";
import { env } from "@/lib/env";

/**
 * Stockage local (fichier JSON) — UNIQUEMENT pour le développement et les démonstrations
 * sans projet Supabase. Mono-instance, non adapté à la production (voir README).
 */

type Row = Record<string, unknown>;
type Data = Record<string, Row[]>;

const UNIQUE_KEYS: Partial<Record<TableName | "local_auth_users", string[]>> = {
  subscriptions: ["user_id"],
  local_auth_users: ["email"],
};

const g = globalThis as unknown as { __studyiaLocal?: LocalStore };

export class LocalStore {
  data: Data;
  file: string;
  private timer: NodeJS.Timeout | null = null;

  constructor(file: string) {
    this.file = path.resolve(file);
    this.data = this.load();
  }

  private load(): Data {
    if (fs.existsSync(this.file)) {
      try {
        return JSON.parse(fs.readFileSync(this.file, "utf8"));
      } catch (e) {
        throw new DbError("Fichier de données local illisible : " + this.file, e);
      }
    }
    const seed = buildSeedCatalog();
    const now = new Date().toISOString();
    const data: Data = {
      school_levels: seed.levels as unknown as Row[],
      subjects: seed.subjects as unknown as Row[],
      curriculum_topics: seed.topics as unknown as Row[],
      curriculum_units: seed.units as unknown as Row[],
      subscription_plans: DEFAULT_PLANS.map((p) => ({ ...p, highlights: planHighlights(p), updated_at: now })),
    };
    this.data = data;
    this.flush();
    return data;
  }

  table(name: string): Row[] {
    if (!this.data[name]) this.data[name] = [];
    return this.data[name];
  }

  persist() {
    if (this.timer) return;
    this.timer = setTimeout(() => {
      this.timer = null;
      this.flush();
    }, 25);
  }

  flush() {
    fs.mkdirSync(path.dirname(this.file), { recursive: true });
    const tmp = this.file + ".tmp";
    fs.writeFileSync(tmp, JSON.stringify(this.data));
    fs.renameSync(tmp, this.file);
  }
}

export function localStore(): LocalStore {
  if (!g.__studyiaLocal) g.__studyiaLocal = new LocalStore(env.localDataFile);
  return g.__studyiaLocal;
}

function matches(row: Row, f?: Filter): boolean {
  if (!f) return true;
  for (const [k, v] of Object.entries(f.eq ?? {})) if (row[k] !== v) return false;
  for (const [k, v] of Object.entries(f.neq ?? {})) if (row[k] === v) return false;
  for (const [k, vs] of Object.entries(f.in ?? {})) if (!vs.includes(row[k])) return false;
  for (const [k, v] of Object.entries(f.gte ?? {})) if (!((row[k] as string | number) >= v)) return false;
  for (const [k, v] of Object.entries(f.lt ?? {})) if (!((row[k] as string | number) < v)) return false;
  for (const k of f.isNull ?? []) if (row[k] !== null && row[k] !== undefined) return false;
  for (const [k, v] of Object.entries(f.ilike ?? {}))
    if (!String(row[k] ?? "").toLowerCase().includes(v.toLowerCase())) return false;
  return true;
}

const clone = <T>(x: T): T => structuredClone(x);

export function createLocalDb(): Db {
  const s = localStore();
  const prepare = (table: TableName, r: Row): Row => {
    const now = new Date().toISOString();
    const row: Row = { ...r };
    if (!("id" in row) && !["exercise_solutions", "stripe_events"].includes(table)) row.id = randomUUID();
    if (!row.created_at && table !== "school_levels" && table !== "subscription_plans") row.created_at = now;
    return row;
  };
  const checkUnique = (table: TableName, row: Row, ignore?: Row) => {
    for (const key of UNIQUE_KEYS[table] ?? []) {
      if (s.table(table).some((r) => r !== ignore && r[key] === row[key])) {
        throw new DbError(`duplicate key value violates unique constraint (${table}.${key})`);
      }
    }
  };
  return {
    async select<T>(table: TableName, opts: SelectOptions = {}) {
      let rows = s.table(table).filter((r) => matches(r, opts.filter));
      for (const o of [...(opts.order ?? [])].reverse()) {
        rows = [...rows].sort((a, b) => {
          const av = a[o.column] as string | number, bv = b[o.column] as string | number;
          if (av === bv) return 0;
          if (av === null || av === undefined) return 1;
          if (bv === null || bv === undefined) return -1;
          return (av < bv ? -1 : 1) * (o.ascending === false ? -1 : 1);
        });
      }
      const start = opts.offset ?? 0;
      rows = rows.slice(start, opts.limit !== undefined ? start + opts.limit : undefined);
      return clone(rows) as T[];
    },
    async selectOne<T>(table: TableName, filter: Filter) {
      const r = s.table(table).find((row) => matches(row, filter));
      return r ? (clone(r) as T) : null;
    },
    async count(table, filter) {
      return s.table(table).filter((r) => matches(r, filter)).length;
    },
    async insert<T>(table: TableName, rows: Partial<T> | Partial<T>[]) {
      const list = (Array.isArray(rows) ? rows : [rows]).map((r) => prepare(table, r as Row));
      list.forEach((r) => checkUnique(table, r));
      s.table(table).push(...list);
      s.persist();
      return clone(list) as T[];
    },
    async upsert<T>(table: TableName, rows: Partial<T> | Partial<T>[], onConflict: string) {
      const keys = onConflict.split(",").map((k) => k.trim());
      const out: Row[] = [];
      for (const raw of Array.isArray(rows) ? rows : [rows]) {
        const r = raw as Row;
        const existing = s.table(table).find((row) => keys.every((k) => (row[k] ?? null) === (r[k] ?? null)));
        if (existing) {
          Object.assign(existing, r);
          out.push(existing);
        } else {
          const row = prepare(table, r);
          s.table(table).push(row);
          out.push(row);
        }
      }
      s.persist();
      return clone(out) as T[];
    },
    async update<T>(table: TableName, filter: Filter, patch: Partial<T>) {
      const rows = s.table(table).filter((r) => matches(r, filter));
      for (const r of rows) {
        checkUnique(table, { ...r, ...patch }, r);
        Object.assign(r, patch);
      }
      s.persist();
      return clone(rows) as T[];
    },
    async delete(table, filter) {
      const all = s.table(table);
      const keep = all.filter((r) => !matches(r, filter));
      s.data[table] = keep;
      s.persist();
    },
  };
}
