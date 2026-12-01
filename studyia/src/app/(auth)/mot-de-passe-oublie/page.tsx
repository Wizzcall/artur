import type { Metadata } from "next";
import { ResetForm } from "@/components/auth-forms";

export const metadata: Metadata = { title: "Mot de passe oublié" };

export default function ResetPage() {
  return <ResetForm />;
}
