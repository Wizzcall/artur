import "server-only";
import type { SupabaseClient } from "@supabase/supabase-js";
import type { Db, Filter, SelectOptions, TableName } from "./types";
import { DbError } from "./types";

/* eslint-disable @typescript-eslint/no-explicit-any */
function applyFilter(q: any, f?: Filter) {
  if (!f) return q;
  for (const [k, v] of Object.entries(f.eq ?? {})) q = v === null ? q.is(k, null) : q.eq(k, v);
  for (const [k, v] of Object.entries(f.neq ?? {})) q = q.neq(k, v);
  for (const [k, vs] of Object.entries(f.in ?? {})) q = q.in(k, vs as unknown[]);
  for (const [k, v] of Object.entries(f.gte ?? {})) q = q.gte(k, v);
  for (const [k, v] of Object.entries(f.lt ?? {})) q = q.lt(k, v);
  for (const k of f.isNull ?? []) q = q.is(k, null);
  for (const [k, v] of Object.entries(f.ilike ?? {})) q = q.ilike(k, `%${v.replace(/[%_]/g, "")}%`);
  return q;
}

function check<T>(res: { data: T | null; error: { message: string } | null }, op: string): T {
  if (res.error) throw new DbError(`${op}: ${res.error.message}`, res.error);
  return res.data as T;
}

export function createSupabaseDb(client: SupabaseClient): Db {
  return {
    async select<T>(table: TableName, opts: SelectOptions = {}) {
      let q: any = client.from(table).select("*");
      q = applyFilter(q, opts.filter);
      for (const o of opts.order ?? []) q = q.order(o.column, { ascending: o.ascending !== false });
      if (opts.limit !== undefined) {
        const from = opts.offset ?? 0;
        q = q.range(from, from + opts.limit - 1);
      }
      return check<T[]>(await q, `select ${table}`) ?? [];
    },
    async selectOne<T>(table: TableName, filter: Filter) {
      const q: any = applyFilter(client.from(table).select("*"), filter).limit(1).maybeSingle();
      return check<T | null>(await q, `selectOne ${table}`);
    },
    async count(table, filter) {
      const q: any = applyFilter(client.from(table).select("*", { count: "exact", head: true }), filter);
      const res = await q;
      if (res.error) throw new DbError(`count ${table}: ${res.error.message}`, res.error);
      return res.count ?? 0;
    },
    async insert<T>(table: TableName, rows: Partial<T> | Partial<T>[]) {
      return check<T[]>(await (client.from(table) as any).insert(rows).select("*"), `insert ${table}`) ?? [];
    },
    async upsert<T>(table: TableName, rows: Partial<T> | Partial<T>[], onConflict: string) {
      return (
        check<T[]>(await (client.from(table) as any).upsert(rows, { onConflict }).select("*"), `upsert ${table}`) ?? []
      );
    },
    async update<T>(table: TableName, filter: Filter, patch: Partial<T>) {
      const q: any = applyFilter((client.from(table) as any).update(patch), filter).select("*");
      return check<T[]>(await q, `update ${table}`) ?? [];
    },
    async delete(table, filter) {
      const q: any = applyFilter(client.from(table).delete(), filter);
      check(await q, `delete ${table}`);
    },
  };
}
