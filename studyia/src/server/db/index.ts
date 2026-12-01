import "server-only";
import { backendKind } from "@/lib/env";
import { createLocalDb } from "./local-store";
import { createSupabaseDb } from "./supabase-store";
import { supabaseServiceClient, supabaseUserClient } from "./supabase-clients";
import type { Db } from "./types";

export type { Db } from "./types";

/** Base de données dans le contexte de l'utilisateur connecté (RLS appliquée sur Supabase). */
export async function userDb(): Promise<Db> {
  if (backendKind() === "supabase") return createSupabaseDb(await supabaseUserClient());
  return createLocalDb();
}

/** Accès privilégié serveur (tables secrètes, webhooks, administration). */
export function serviceDb(): Db {
  if (backendKind() === "supabase") return createSupabaseDb(supabaseServiceClient());
  return createLocalDb();
}
