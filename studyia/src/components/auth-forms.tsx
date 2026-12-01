"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { Eye, EyeOff, MailCheck } from "lucide-react";
import { Alert, Button, Input, Label } from "@/components/ui";
import { api, errorMessage } from "@/lib/client-api";

export function SignInForm({ initialError }: { initialError?: string }) {
  const router = useRouter();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [show, setShow] = useState(false);
  const [error, setError] = useState(initialError ?? "");
  const [loading, setLoading] = useState(false);

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    setError("");
    setLoading(true);
    try {
      const res = await api<{ redirect: string }>("/api/auth/signin", { body: { email, password } });
      router.push(res.redirect);
      router.refresh();
    } catch (err) {
      setError(errorMessage(err));
      setLoading(false);
    }
  }

  return (
    <form onSubmit={submit} className="space-y-4" noValidate>
      <div>
        <h1 className="font-display text-2xl font-bold">Content de te revoir 👋</h1>
        <p className="mt-1 text-sm text-muted">Connecte-toi pour retrouver ton programme.</p>
      </div>
      {error && <Alert tone="danger">{error}</Alert>}
      <div>
        <Label htmlFor="email">Adresse e-mail</Label>
        <Input id="email" type="email" autoComplete="email" required value={email} onChange={(e) => setEmail(e.target.value)} />
      </div>
      <div>
        <div className="flex items-center justify-between">
          <Label htmlFor="password">Mot de passe</Label>
          <Link href="/mot-de-passe-oublie" className="mb-1.5 text-xs font-medium text-brand hover:underline">Mot de passe oublié ?</Link>
        </div>
        <PasswordInput id="password" value={password} onChange={setPassword} show={show} setShow={setShow} autoComplete="current-password" />
      </div>
      <Button type="submit" className="w-full" loading={loading}>Se connecter</Button>
      <p className="text-center text-sm text-muted">Pas encore de compte ? <Link href="/inscription" className="font-semibold text-brand hover:underline">Commencer gratuitement</Link></p>
    </form>
  );
}

function PasswordInput({ id, value, onChange, show, setShow, autoComplete }: { id: string; value: string; onChange: (v: string) => void; show: boolean; setShow: (v: boolean) => void; autoComplete: string }) {
  return (
    <div className="relative">
      <Input id={id} type={show ? "text" : "password"} autoComplete={autoComplete} required value={value} onChange={(e) => onChange(e.target.value)} className="pr-11" />
      <button type="button" onClick={() => setShow(!show)} className="absolute inset-y-0 right-0 grid w-11 place-items-center text-muted hover:text-text" aria-label={show ? "Masquer le mot de passe" : "Afficher le mot de passe"}>
        {show ? <EyeOff className="size-4" /> : <Eye className="size-4" />}
      </button>
    </div>
  );
}

export function SignUpForm() {
  const router = useRouter();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [show, setShow] = useState(false);
  const [acceptTerms, setAcceptTerms] = useState(false);
  const [ageConfirmation, setAge] = useState(false);
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(false);
  const [confirmEmail, setConfirmEmail] = useState(false);

  const checks = [
    { ok: password.length >= 8, label: "8 caractères minimum" },
    { ok: /[a-zA-Z]/.test(password), label: "une lettre" },
    { ok: /[0-9]/.test(password), label: "un chiffre" },
  ];

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    setError("");
    setLoading(true);
    try {
      const res = await api<{ needsEmailConfirmation: boolean }>("/api/auth/signup", { body: { email, password, acceptTerms, ageConfirmation } });
      if (res.needsEmailConfirmation) {
        setConfirmEmail(true);
        setLoading(false);
        return;
      }
      router.push("/onboarding");
      router.refresh();
    } catch (err) {
      setError(errorMessage(err));
      setLoading(false);
    }
  }

  if (confirmEmail) {
    return (
      <div className="text-center">
        <div className="mx-auto grid size-14 place-items-center rounded-2xl bg-brand-soft text-brand"><MailCheck className="size-7" /></div>
        <h1 className="mt-4 font-display text-2xl font-bold">Vérifie ta boîte mail</h1>
        <p className="mt-2 text-sm text-muted">Si cette adresse n&apos;est pas déjà utilisée, un lien de confirmation vient d&apos;être envoyé à <b>{email}</b>. Clique dessus pour activer ton compte et construire ton programme.</p>
        <Link href="/connexion" className="mt-6 inline-block text-sm font-semibold text-brand hover:underline">Retour à la connexion</Link>
      </div>
    );
  }

  return (
    <form onSubmit={submit} className="space-y-4" noValidate>
      <div>
        <h1 className="font-display text-2xl font-bold">Crée ton compte</h1>
        <p className="mt-1 text-sm text-muted">Gratuit, sans carte bancaire. Seule ton adresse e-mail est demandée.</p>
      </div>
      {error && <Alert tone="danger">{error}</Alert>}
      <div>
        <Label htmlFor="email">Adresse e-mail</Label>
        <Input id="email" type="email" autoComplete="email" required value={email} onChange={(e) => setEmail(e.target.value)} />
      </div>
      <div>
        <Label htmlFor="password">Mot de passe</Label>
        <PasswordInput id="password" value={password} onChange={setPassword} show={show} setShow={setShow} autoComplete="new-password" />
        <ul className="mt-2 flex flex-wrap gap-x-3 gap-y-1 text-xs">
          {checks.map((c) => <li key={c.label} className={c.ok ? "text-success" : "text-muted"}>{c.ok ? "✓" : "○"} {c.label}</li>)}
        </ul>
      </div>
      <label className="flex items-start gap-2.5 text-sm">
        <input type="checkbox" className="mt-1 size-4 accent-[var(--brand)]" checked={ageConfirmation} onChange={(e) => setAge(e.target.checked)} />
        <span>J&apos;ai 15 ans ou plus, <b>ou</b> un parent / représentant légal a donné son accord pour mon inscription.</span>
      </label>
      <label className="flex items-start gap-2.5 text-sm">
        <input type="checkbox" className="mt-1 size-4 accent-[var(--brand)]" checked={acceptTerms} onChange={(e) => setAcceptTerms(e.target.checked)} />
        <span>J&apos;accepte les <Link href="/cgu" target="_blank" className="font-semibold text-brand hover:underline">conditions d&apos;utilisation</Link> et la <Link href="/confidentialite" target="_blank" className="font-semibold text-brand hover:underline">politique de confidentialité</Link>.</span>
      </label>
      <Button type="submit" className="w-full" loading={loading} disabled={!acceptTerms || !ageConfirmation || checks.some((c) => !c.ok) || !email}>Créer mon compte</Button>
      <p className="text-center text-sm text-muted">Déjà inscrit ? <Link href="/connexion" className="font-semibold text-brand hover:underline">Se connecter</Link></p>
    </form>
  );
}

export function ResetForm() {
  const [email, setEmail] = useState("");
  const [done, setDone] = useState(false);
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(false);
  async function submit(e: React.FormEvent) {
    e.preventDefault();
    setLoading(true);
    setError("");
    try {
      await api("/api/auth/reset", { body: { email } });
      setDone(true);
    } catch (err) {
      setError(errorMessage(err));
    }
    setLoading(false);
  }
  return (
    <form onSubmit={submit} className="space-y-4">
      <h1 className="font-display text-2xl font-bold">Mot de passe oublié</h1>
      {done ? (
        <Alert tone="success">Si un compte existe avec cette adresse, un lien de réinitialisation vient d&apos;être envoyé.</Alert>
      ) : (
        <>
          <p className="text-sm text-muted">Indique ton adresse e-mail : nous t&apos;enverrons un lien pour choisir un nouveau mot de passe.</p>
          {error && <Alert tone="danger">{error}</Alert>}
          <Input type="email" required value={email} onChange={(e) => setEmail(e.target.value)} placeholder="toi@exemple.fr" aria-label="Adresse e-mail" />
          <Button type="submit" className="w-full" loading={loading}>Envoyer le lien</Button>
        </>
      )}
      <Link href="/connexion" className="block text-center text-sm font-semibold text-brand hover:underline">Retour à la connexion</Link>
    </form>
  );
}
