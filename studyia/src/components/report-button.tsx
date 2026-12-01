"use client";

import { useState } from "react";
import { Flag } from "lucide-react";
import { api, errorMessage } from "@/lib/client-api";
import { Button, Textarea } from "@/components/ui";

/** Signaler un contenu incorrect ou inapproprié (traité dans l'espace administrateur). */
export function ReportButton({ targetType, targetId, excerpt }: { targetType: "exercise" | "tutor_message" | "assessment" | "content"; targetId?: string; excerpt?: string }) {
  const [open, setOpen] = useState(false);
  const [reason, setReason] = useState("");
  const [state, setState] = useState<"idle" | "sending" | "sent" | string>("idle");
  if (state === "sent") return <span className="text-xs text-success">Merci, signalement envoyé.</span>;
  if (!open) {
    return (
      <button onClick={() => setOpen(true)} className="inline-flex items-center gap-1 text-xs text-muted hover:text-danger">
        <Flag className="size-3.5" /> Signaler
      </button>
    );
  }
  return (
    <div className="mt-2 w-full space-y-2 rounded-xl border border-border bg-surface-2 p-3">
      <Textarea value={reason} onChange={(e) => setReason(e.target.value)} placeholder="Qu'est-ce qui ne va pas ? (erreur, contenu inapproprié…)" className="min-h-16" maxLength={1000} />
      {state !== "idle" && state !== "sending" && <p className="text-xs text-danger">{state}</p>}
      <div className="flex gap-2">
        <Button size="sm" loading={state === "sending"} onClick={async () => {
          setState("sending");
          try {
            await api("/api/reports", { body: { targetType, targetId: targetId ?? null, reason, excerpt: excerpt?.slice(0, 2000) ?? null } });
            setState("sent");
          } catch (e) {
            setState(errorMessage(e));
          }
        }}>Envoyer</Button>
        <Button size="sm" variant="ghost" onClick={() => setOpen(false)}>Annuler</Button>
      </div>
    </div>
  );
}
