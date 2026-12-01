"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { api, errorMessage } from "@/lib/client-api";
import { Button } from "@/components/ui";

/** Bouton d'action administrateur : appelle l'API puis rafraîchit la page serveur. */
export function AdminAction({ url, method = "PATCH", body, label, variant = "outline", confirmText }: { url: string; method?: string; body?: unknown; label: string; variant?: "primary" | "outline" | "danger" | "secondary" | "ghost"; confirmText?: string }) {
  const router = useRouter();
  const [busy, setBusy] = useState(false);
  return (
    <Button size="sm" variant={variant} loading={busy} onClick={async () => {
      if (confirmText && !confirm(confirmText)) return;
      setBusy(true);
      try {
        await api(url, { method, body: body ?? {} });
        router.refresh();
      } catch (e) {
        alert(errorMessage(e));
      }
      setBusy(false);
    }}>{label}</Button>
  );
}

/** Formulaire JSON générique : champs simples => corps de requête. */
export function AdminForm({ url, method = "POST", fields, submitLabel, transform }: {
  url: string;
  method?: string;
  submitLabel: string;
  fields: { name: string; label: string; type?: "text" | "number" | "textarea" | "select" | "checkbox"; options?: { value: string; label: string }[]; defaultValue?: string | number | boolean; placeholder?: string }[];
  transform?: (v: Record<string, string | boolean>) => unknown;
}) {
  const router = useRouter();
  const [busy, setBusy] = useState(false);
  const [msg, setMsg] = useState("");
  return (
    <form className="grid gap-3 sm:grid-cols-2" onSubmit={async (e) => {
      e.preventDefault();
      const fd = new FormData(e.currentTarget);
      const v: Record<string, string | boolean> = {};
      for (const f of fields) v[f.name] = f.type === "checkbox" ? fd.get(f.name) === "on" : String(fd.get(f.name) ?? "");
      setBusy(true);
      setMsg("");
      try {
        await api(url, { method, body: transform ? transform(v) : v });
        setMsg("Enregistré ✓");
        router.refresh();
      } catch (err) {
        setMsg(errorMessage(err));
      }
      setBusy(false);
    }}>
      {fields.map((f) => (
        <label key={f.name} className={f.type === "textarea" ? "sm:col-span-2" : ""}>
          <span className="mb-1 block text-xs font-medium text-muted">{f.label}</span>
          {f.type === "textarea" ? (
            <textarea name={f.name} defaultValue={String(f.defaultValue ?? "")} placeholder={f.placeholder} className="min-h-20 w-full rounded-lg border border-border bg-surface px-3 py-2 text-sm" />
          ) : f.type === "select" ? (
            <select name={f.name} defaultValue={String(f.defaultValue ?? "")} className="w-full rounded-lg border border-border bg-surface px-3 py-2 text-sm">{f.options?.map((o) => <option key={o.value} value={o.value}>{o.label}</option>)}</select>
          ) : f.type === "checkbox" ? (
            <input type="checkbox" name={f.name} defaultChecked={Boolean(f.defaultValue)} className="size-4 accent-[var(--brand)]" />
          ) : (
            <input name={f.name} type={f.type ?? "text"} defaultValue={f.defaultValue as string | number | undefined} placeholder={f.placeholder} className="w-full rounded-lg border border-border bg-surface px-3 py-2 text-sm" />
          )}
        </label>
      ))}
      <div className="flex items-center gap-3 sm:col-span-2">
        <Button type="submit" size="sm" loading={busy}>{submitLabel}</Button>
        {msg && <span className="text-xs text-muted">{msg}</span>}
      </div>
    </form>
  );
}
