import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { SignUpForm } from "@/components/auth-forms";
import { getSessionUser } from "@/server/auth";

export const metadata: Metadata = { title: "Inscription" };

export default async function SignUpPage() {
  if (await getSessionUser()) redirect("/app");
  return <SignUpForm />;
}
