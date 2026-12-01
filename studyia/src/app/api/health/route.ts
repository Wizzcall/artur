import { NextResponse } from "next/server";
import { backendKind, stripeMode } from "@/lib/env";
import { aiStatus } from "@/server/ai/providers";
import { serviceDb } from "@/server/db";

/** Sonde de disponibilité (load balancer / monitoring). N'expose aucune donnée sensible. */
export async function GET() {
  try {
    await serviceDb().count("subscription_plans");
    const ai = aiStatus();
    return NextResponse.json({ status: "ok", backend: backendKind(), ai: ai.provider, billing: stripeMode() });
  } catch {
    return NextResponse.json({ status: "error" }, { status: 503 });
  }
}
