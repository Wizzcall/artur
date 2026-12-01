"use client";

import { Bar, BarChart, CartesianGrid, Line, LineChart, ReferenceLine, ResponsiveContainer, Tooltip, XAxis, YAxis } from "recharts";

/**
 * Graphiques à une seule série : couleur de marque unique (pas de légende nécessaire, le titre nomme la série),
 * barres fines à extrémités arrondies, grille discrète, info-bulle au survol, valeurs en encre de texte.
 */

const axis = { stroke: "var(--muted)", fontSize: 11, tickLine: false, axisLine: false } as const;

function TooltipBox({ title, lines }: { title: string; lines: string[] }) {
  return (
    <div className="rounded-xl border border-border bg-surface px-3 py-2 text-xs shadow-lg">
      <p className="font-semibold text-text">{title}</p>
      {lines.map((l) => <p key={l} className="text-muted">{l}</p>)}
    </div>
  );
}

const shortDate = (d: string) => new Date(d + "T12:00:00").toLocaleDateString("fr-FR", { day: "numeric", month: "short" });

export function ActivityChart({ data }: { data: { date: string; exercises: number; correct: number }[] }) {
  return (
    <div className="h-48 w-full" role="img" aria-label="Exercices réalisés par jour sur 14 jours">
      <ResponsiveContainer>
        <BarChart data={data} margin={{ top: 8, right: 4, left: -24, bottom: 0 }} barCategoryGap="30%">
          <CartesianGrid vertical={false} stroke="var(--border)" strokeDasharray="3 3" />
          <XAxis dataKey="date" tickFormatter={shortDate} {...axis} interval="preserveStartEnd" minTickGap={16} />
          <YAxis allowDecimals={false} {...axis} />
          <Tooltip cursor={{ fill: "var(--surface-2)" }} content={({ active, payload }) => {
            if (!active || !payload?.length) return null;
            const p = payload[0].payload as { date: string; exercises: number; correct: number };
            return <TooltipBox title={shortDate(p.date)} lines={[`${p.exercises} exercice${p.exercises > 1 ? "s" : ""}`, `${p.correct} réussi${p.correct > 1 ? "s" : ""}`]} />;
          }} />
          <Bar dataKey="exercises" fill="var(--brand)" radius={[4, 4, 0, 0]} maxBarSize={18} />
        </BarChart>
      </ResponsiveContainer>
    </div>
  );
}

export function ScoresChart({ data, target }: { data: { date: string; score: number; title: string }[]; target: number | null }) {
  return (
    <div className="h-48 w-full" role="img" aria-label="Notes des évaluations d'entraînement sur 20">
      <ResponsiveContainer>
        <LineChart data={data.map((d, i) => ({ ...d, i: i + 1 }))} margin={{ top: 8, right: 8, left: -24, bottom: 0 }}>
          <CartesianGrid vertical={false} stroke="var(--border)" strokeDasharray="3 3" />
          <XAxis dataKey="i" {...axis} tickFormatter={(v) => `#${v}`} />
          <YAxis domain={[0, 20]} ticks={[0, 5, 10, 15, 20]} {...axis} />
          {target !== null && <ReferenceLine y={target} stroke="var(--cyan)" strokeDasharray="5 5" label={{ value: `Objectif ${target}`, position: "insideTopRight", fill: "var(--muted)", fontSize: 11 }} />}
          <Tooltip cursor={{ stroke: "var(--border)" }} content={({ active, payload }) => {
            if (!active || !payload?.length) return null;
            const p = payload[0].payload as { date: string; score: number; title: string };
            return <TooltipBox title={`${String(p.score).replace(".", ",")}/20`} lines={[p.title, shortDate(p.date)]} />;
          }} />
          <Line type="monotone" dataKey="score" stroke="var(--brand)" strokeWidth={2} dot={{ r: 4, fill: "var(--brand)", stroke: "var(--surface)", strokeWidth: 2 }} activeDot={{ r: 6 }} />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
}

export function MasteryChart({ data }: { data: { name: string; mastery: number }[] }) {
  return (
    <div className="w-full" style={{ height: Math.max(120, data.length * 36) }} role="img" aria-label="Indice de maîtrise par matière">
      <ResponsiveContainer>
        <BarChart data={data} layout="vertical" margin={{ top: 0, right: 16, left: 0, bottom: 0 }} barCategoryGap="28%">
          <CartesianGrid horizontal={false} stroke="var(--border)" strokeDasharray="3 3" />
          <XAxis type="number" domain={[0, 100]} {...axis} tickFormatter={(v) => `${v} %`} />
          <YAxis type="category" dataKey="name" width={120} {...axis} tick={{ fill: "var(--text)", fontSize: 12 }} />
          <Tooltip cursor={{ fill: "var(--surface-2)" }} content={({ active, payload }) => {
            if (!active || !payload?.length) return null;
            const p = payload[0].payload as { name: string; mastery: number };
            return <TooltipBox title={p.name} lines={[`Maîtrise : ${p.mastery} %`]} />;
          }} />
          <Bar dataKey="mastery" fill="var(--brand)" radius={[0, 4, 4, 0]} maxBarSize={16} />
        </BarChart>
      </ResponsiveContainer>
    </div>
  );
}
