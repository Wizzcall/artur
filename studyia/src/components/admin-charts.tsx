"use client";

import { Bar, BarChart, CartesianGrid, ResponsiveContainer, Tooltip, XAxis, YAxis } from "recharts";

const fmt = (d: string) => new Date(d + "T12:00:00").toLocaleDateString("fr-FR", { day: "numeric", month: "short" });

export function SignupsChart({ data }: { data: { date: string; count: number }[] }) {
  return (
    <div className="h-56 w-full" role="img" aria-label="Inscriptions par jour sur 30 jours">
      <ResponsiveContainer>
        <BarChart data={data} margin={{ top: 8, right: 4, left: -24, bottom: 0 }} barCategoryGap="25%">
          <CartesianGrid vertical={false} stroke="var(--border)" strokeDasharray="3 3" />
          <XAxis dataKey="date" tickFormatter={fmt} stroke="var(--muted)" fontSize={11} tickLine={false} axisLine={false} minTickGap={20} />
          <YAxis allowDecimals={false} stroke="var(--muted)" fontSize={11} tickLine={false} axisLine={false} />
          <Tooltip cursor={{ fill: "var(--surface-2)" }} content={({ active, payload }) => {
            if (!active || !payload?.length) return null;
            const p = payload[0].payload as { date: string; count: number };
            return <div className="rounded-xl border border-border bg-surface px-3 py-2 text-xs shadow-lg"><p className="font-semibold">{fmt(p.date)}</p><p className="text-muted">{p.count} inscription{p.count > 1 ? "s" : ""}</p></div>;
          }} />
          <Bar dataKey="count" fill="var(--brand)" radius={[4, 4, 0, 0]} maxBarSize={14} />
        </BarChart>
      </ResponsiveContainer>
    </div>
  );
}
