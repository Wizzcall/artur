import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { SignInForm } from "@/components/auth-forms";
import { getSessionUser } from "@/server/auth";

export const metadata: Metadata = { title: "Connexion" };

export default async function SignInPage({ searchParams }: { searchParams: Promise<{ error?: string }> }) {
  if (await getSessionUser()) redirect("/app");
  const { error } = await searchParams;
  return <SignInForm initialError={error === "lien" ? "Ce lien n'est plus valide. Connecte-toi ou demande un nouveau lien." : undefined} />;
}
