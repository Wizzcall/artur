"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { Download, GraduationCap, ShieldAlert, UserRound } from "lucide-react";
import { Alert, Button, ButtonLink, Card, CardTitle, Input, Label } from "@/components/ui";
import { api, errorMessage } from "@/lib/client-api";

export function AccountForms({ email, profile, levelLabel, subjects, canChangePassword }: {
  email: string;
  profile: { displayName: string; currentAverage: number | null; targetAverage: number };
  levelLabel: string;
  subjects: string[];
  canChangePassword: boolean;
}) {
  const router = useRouter();
  const [name, setName] = useState(profile.displayName);
  const [current, setCurrent] = useState(profile.currentAverage === null ? "" : String(profile.currentAverage));
  const [target, setTarget] = useState(String(profile.targetAverage));
  const [msg, setMsg] = useState<{ tone: "success" | "danger"; text: string } | null>(null);
  const [busy, setBusy] = useState("");
  const [confirmText, setConfirmText] = useState("");

  const toNum = (v: string) => (v.trim() === "" ? null : Math.round(Number(v.replace(",", ".")) * 2) / 2);

  async function save() {
    setBusy("save");
    setMsg(null);
    try {
      await api("/api/profile", { method: "PATCH", body: { displayName: name || null, currentAverage: toNum(current), targetAverage: toNum(target) ?? 12 } });
      setMsg({ tone: "success", text: "Profil enregistré." });
      router.refresh();
    } catch (e) {
      setMsg({ tone: "danger", text: errorMessage(e) });
    }
    setBusy("");
  }

  async function remove() {
    setBusy("delete");
    try {
      await api("/api/account", { method: "DELETE", body: { confirm: confirmText } });
      window.location.href = "/";
    } catch (e) {
      setMsg({ tone: "danger", text: errorMessage(e) });
      setBusy("");
    }
  }

  return (
    <div className="grid gap-6 lg:grid-cols-2">
      <Card>
        <CardTitle icon={<UserRound className="size-4" />}>Profil</CardTitle>
        <div className="space-y-4">
          <div><Label>Adresse e-mail</Label><Input value={email} disabled /></div>
          <div><Label htmlFor="n">Prénom ou pseudo (facultatif)</Label><Input id="n" maxLength={40} value={name} onChange={(e) => setName(e.target.value)} /></div>
          <div className="grid grid-cols-2 gap-3">
            <div><Label htmlFor="c">Moyenne actuelle</Label><Input id="c" inputMode="decimal" placeholder="Non renseignée" value={current} onChange={(e) => setCurrent(e.target.value)} /></div>
            <div><Label htmlFor="t">Moyenne visée</Label><Input id="t" inputMode="decimal" value={target} onChange={(e) => setTarget(e.target.value)} /></div>
          </div>
          {msg && <Alert tone={msg.tone}>{msg.text}</Alert>}
          <Button onClick={save} loading={busy === "save"}>Enregistrer</Button>
        </div>
      </Card>

      <Card>
        <CardTitle icon={<GraduationCap className="size-4" />}>Scolarité</CardTitle>
        <p className="text-sm"><span className="text-muted">Classe :</span> {levelLabel}</p>
        <p className="mt-1 text-sm"><span className="text-muted">Matières :</span> {subjects.join(", ") || "—"}</p>
        <p className="mt-4 text-sm text-muted">Changement de classe, de matières ou de difficultés : refais le questionnaire. Ton programme sera recalculé (ton historique est conservé).</p>
        <ButtonLink href="/onboarding" variant="secondary" className="mt-4">Refaire le questionnaire</ButtonLink>
        {canChangePassword && <p className="mt-6 text-sm text-muted">Mot de passe : utilise « Mot de passe oublié » sur la page de connexion pour en choisir un nouveau.</p>}
      </Card>

      <Card>
        <CardTitle icon={<Download className="size-4" />}>Mes données</CardTitle>
        <p className="text-sm text-muted">Télécharge l&apos;ensemble de tes données (profil, programme, exercices, évaluations, consommation) au format JSON.</p>
        <a href="/api/account/export" className="mt-4 inline-flex h-11 items-center gap-2 rounded-xl border border-border px-5 text-sm font-semibold hover:bg-surface-2"><Download className="size-4" /> Exporter mes données</a>
      </Card>

      <Card className="border-danger/30">
        <CardTitle icon={<ShieldAlert className="size-4" />}>Supprimer mon compte</CardTitle>
        <p className="text-sm text-muted">Suppression immédiate et définitive de ton compte et de toutes tes données. Un abonnement payant en cours est résilié immédiatement.</p>
        <Label htmlFor="del" className="mt-4">Tape <b>SUPPRIMER</b> pour confirmer</Label>
        <Input id="del" value={confirmText} onChange={(e) => setConfirmText(e.target.value)} />
        <Button variant="danger" className="mt-4" disabled={confirmText !== "SUPPRIMER"} loading={busy === "delete"} onClick={remove}>Supprimer définitivement</Button>
      </Card>
    </div>
  );
}
