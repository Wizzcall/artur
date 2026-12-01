import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { requirePageUser } from "@/server/auth";
import { getPlan } from "@/server/services/subscriptions";
import { stripeMode } from "@/lib/env";
import { DemoCheckout } from "./demo-checkout";
import type { PlanId } from "@/lib/types";

export const metadata: Metadata = { title: "Paiement (démonstration)" };

export default async function DemoCheckoutPage({ searchParams }: { searchParams: Promise<{ plan?: string }> }) {
  await requirePageUser();
  if (stripeMode() !== "demo") redirect("/app/abonnement");
  const { plan: planId } = await searchParams;
  if (!planId || !["standard", "expert", "maximum"].includes(planId)) redirect("/app/abonnement");
  const plan = await getPlan(planId as PlanId);
  return <DemoCheckout plan={{ id: plan.id, name: plan.name, price_cents: plan.price_cents, currency: plan.currency, quota: plan.monthly_ai_quota }} />;
}
