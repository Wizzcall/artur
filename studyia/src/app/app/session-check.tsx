"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { Check } from "lucide-react";
import { api } from "@/lib/client-api";
import { cn } from "@/components/ui";

export function SessionCheck({ id, done }: { id: string; done: boolean }) {
  const router = useRouter();
  const [state, setState] = useState(done);
  const [busy, setBusy] = useState(false);
  async function toggle() {
    setBusy(true);
    const next = !state;
    setState(next);
    try {
      await api(`/api/plan/sessions/${id}`, { method: "PATCH", body: { status: next ? "done" : "planned" } });
      router.refresh();
    } catch {
      setState(!next);
    }
    setBusy(false);
  }
  return (
    <button onClick={toggle} disabled={busy} className={cn("grid size-7 shrink-0 place-items-center rounded-lg border-2 transition", state ? "border-success bg-success text-white" : "border-border hover:border-brand")} aria-label={state ? "Marquer comme non faite" : "Marquer comme faite"} aria-pressed={state}>
      {state && <Check className="size-4" />}
    </button>
  );
}
