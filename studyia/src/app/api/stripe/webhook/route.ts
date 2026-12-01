import { NextResponse } from "next/server";
import { ApiError } from "@/server/api";
import { handleStripeWebhook } from "@/server/services/billing";

export const runtime = "nodejs";

/** Webhook Stripe : le corps brut est indispensable à la vérification de signature. */
export async function POST(req: Request) {
  const raw = await req.text();
  try {
    const res = await handleStripeWebhook(raw, req.headers.get("stripe-signature"));
    return NextResponse.json(res);
  } catch (e) {
    if (e instanceof ApiError) return NextResponse.json({ error: e.message }, { status: e.status });
    console.error("[stripe] échec du traitement du webhook", e);
    // 500 => Stripe réessaiera automatiquement.
    return NextResponse.json({ error: "Erreur de traitement" }, { status: 500 });
  }
}
