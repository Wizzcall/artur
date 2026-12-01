import "server-only";
import { createServerClient } from "@supabase/ssr";
import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import { cookies } from "next/headers";
import { env } from "@/lib/env";

/** Client soumis aux politiques RLS, authentifié avec la session (cookies) de l'utilisateur. */
export async function supabaseUserClient(): Promise<SupabaseClient> {
  const store = await cookies();
  return createServerClient(env.supabaseUrl, env.supabaseAnonKey, {
    cookies: {
      getAll: () => store.getAll(),
      setAll: (list) => {
        try {
          list.forEach(({ name, value, options }) => store.set(name, value, options));
        } catch {
          // Appel depuis un Server Component : le rafraîchissement est géré par proxy.ts.
        }
      },
    },
  });
}

let service: SupabaseClient | null = null;
/** Client « service role » : contourne RLS. À n'utiliser que côté serveur, après contrôle des droits. */
export function supabaseServiceClient(): SupabaseClient {
  if (!service) {
    service = createClient(env.supabaseUrl, env.supabaseServiceRoleKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
  }
  return service;
}
