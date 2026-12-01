/** Appel des routes API depuis le navigateur, avec erreurs lisibles. */
export class ClientApiError extends Error {
  constructor(public status: number, public code: string, message: string, public details?: unknown) {
    super(message);
  }
}

export async function api<T = unknown>(url: string, init: { method?: string; body?: unknown } = {}): Promise<T> {
  const res = await fetch(url, {
    method: init.method ?? (init.body !== undefined ? "POST" : "GET"),
    headers: init.body !== undefined ? { "Content-Type": "application/json" } : undefined,
    body: init.body !== undefined ? JSON.stringify(init.body) : undefined,
    credentials: "same-origin",
  });
  let data: unknown = null;
  try {
    data = await res.json();
  } catch {
    // réponse vide
  }
  if (!res.ok) {
    const err = (data as { error?: { code?: string; message?: string; details?: unknown } })?.error;
    throw new ClientApiError(res.status, err?.code ?? "ERROR", err?.message ?? "Une erreur est survenue.", err?.details);
  }
  return data as T;
}

export function errorMessage(e: unknown) {
  if (e instanceof ClientApiError) {
    const fe = (e.details as { fieldErrors?: Record<string, string[]> })?.fieldErrors;
    const first = fe ? Object.values(fe).flat()[0] : null;
    return first ? `${e.message} ${first}` : e.message;
  }
  return "Connexion impossible. Vérifie ta connexion internet.";
}
