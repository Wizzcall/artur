/**
 * Génère supabase/seed.sql à partir du catalogue TypeScript (source unique de vérité).
 * Usage : npm run db:seed-sql
 */
import fs from "node:fs";
import path from "node:path";
import { buildSeedCatalog } from "../src/server/seed/catalog";
import { DEFAULT_PLANS, planHighlights } from "../src/lib/plans";

const q = (v: unknown): string => {
  if (v === null || v === undefined) return "null";
  if (typeof v === "number") return String(v);
  if (typeof v === "boolean") return v ? "true" : "false";
  if (typeof v === "object") return `'${JSON.stringify(v).replace(/'/g, "''")}'::jsonb`;
  return `'${String(v).replace(/'/g, "''")}'`;
};

function insert(table: string, rows: Record<string, unknown>[], conflict: string) {
  if (!rows.length) return "";
  const cols = Object.keys(rows[0]);
  const values = rows.map((r) => `  (${cols.map((c) => q(r[c])).join(", ")})`).join(",\n");
  return `insert into public.${table} (${cols.join(", ")}) values\n${values}\non conflict (${conflict}) do nothing;\n\n`;
}

const seed = buildSeedCatalog();
let sql = "-- Fichier généré par scripts/generate-seed-sql.ts — ne pas modifier à la main.\n";
sql += "-- Les chapitres sont une base de travail NON VÉRIFIÉE (verification_status = 'unverified').\n\n";
sql += insert("school_levels", seed.levels as never, "id");
sql += insert("subjects", seed.subjects.map((s) => ({ ...s })) as never, "id");
sql += insert("curriculum_topics", seed.topics.map(({ created_at: _c, ...t }) => t) as never, "id");
sql += insert("curriculum_units", seed.units.map(({ created_at: _c, ...u }) => u) as never, "id");
sql += insert(
  "subscription_plans",
  DEFAULT_PLANS.map((p) => ({ ...p, highlights: planHighlights(p) })) as never,
  "id",
);
const out = path.resolve(__dirname, "../supabase/seed.sql");
fs.writeFileSync(out, sql);
console.log(`seed.sql écrit (${seed.subjects.length} matières, ${seed.topics.length} chapitres, ${seed.units.length} unités).`);
