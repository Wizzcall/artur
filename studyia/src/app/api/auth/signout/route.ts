import { NextResponse } from "next/server";
import { signOut } from "@/server/auth";
import { env } from "@/lib/env";

export async function POST() {
  await signOut();
  return NextResponse.json({ ok: true });
}

export async function GET() {
  await signOut();
  return NextResponse.redirect(new URL("/", env.appUrl));
}
