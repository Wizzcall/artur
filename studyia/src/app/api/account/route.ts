import { z } from "zod";
import { NextResponse } from "next/server";
import { parseBody, userRoute, errors } from "@/server/api";
import { deleteAccount } from "@/server/services/account";
import { signOut } from "@/server/auth";

export const DELETE = userRoute(async (req, { profile }) => {
  const { confirm } = await parseBody(req, z.object({ confirm: z.string() }));
  if (confirm !== "SUPPRIMER") throw errors.badRequest("Tape SUPPRIMER pour confirmer.");
  await deleteAccount(profile);
  await signOut().catch(() => undefined);
  return NextResponse.json({ ok: true });
});
