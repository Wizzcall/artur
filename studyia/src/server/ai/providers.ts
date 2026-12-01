import "server-only";
import Anthropic from "@anthropic-ai/sdk";
import { env } from "@/lib/env";

export interface ChatMessage {
  role: "user" | "assistant";
  content: string;
}

export interface CompletionRequest {
  system: string;
  messages: ChatMessage[];
  maxTokens: number;
  json?: boolean;
  effort?: "low" | "medium" | "high";
}

export interface AIProvider {
  id: "anthropic" | "openai-compatible" | "mock";
  model: string;
  complete(req: CompletionRequest): Promise<string>;
}

export class AIError extends Error {
  constructor(public code: "UNAVAILABLE" | "RATE_LIMITED" | "REFUSAL" | "INVALID_OUTPUT" | "CONFIG", message: string) {
    super(message);
  }
}

export const DEFAULT_ANTHROPIC_MODEL = "claude-opus-5-5";
// Modèles acceptant le repli automatique côté serveur en cas de refus de sécurité.
const SERVER_FALLBACK_MODELS = new Set(["claude-opus-5-5", "claude-opus-5", "claude-sonnet-5-5", "claude-fable-5-1", "claude-fable-5-2"]);

class AnthropicProvider implements AIProvider {
  id = "anthropic" as const;
  model = env.aiModel || DEFAULT_ANTHROPIC_MODEL;
  private client = new Anthropic({ apiKey: env.aiApiKey, timeout: env.aiTimeoutMs, maxRetries: 2 });

  async complete(req: CompletionRequest): Promise<string> {
    const useFallback = SERVER_FALLBACK_MODELS.has(this.model);
    const params = {
      model: this.model,
      max_tokens: req.maxTokens,
      system: req.system,
      messages: req.messages,
      output_config: { effort: req.effort ?? "low" },
      ...(useFallback ? { betas: ["server-side-fallback-2026-07-01"], fallbacks: "default" } : {}),
    };
    try {
      // eslint-disable-next-line @typescript-eslint/no-explicit-any
      const res: any = useFallback ? await this.client.beta.messages.create(params as any) : await this.client.messages.create(params as any);
      if (res.stop_reason === "refusal") {
        throw new AIError("REFUSAL", "Le professeur IA ne peut pas répondre à cette demande. Reformule ta question en lien avec tes cours.");
      }
      const text = (res.content as { type: string; text?: string }[])
        .filter((b) => b.type === "text")
        .map((b) => b.text ?? "")
        .join("")
        .trim();
      if (!text) throw new AIError("INVALID_OUTPUT", "Réponse vide du modèle.");
      return text;
    } catch (e) {
      if (e instanceof AIError) throw e;
      if (e instanceof Anthropic.RateLimitError) throw new AIError("RATE_LIMITED", "Le service IA est très sollicité. Réessaie dans un instant.");
      if (e instanceof Anthropic.AuthenticationError || e instanceof Anthropic.PermissionDeniedError) {
        console.error("[ai] clé API refusée par le fournisseur");
        throw new AIError("CONFIG", "Le service IA est mal configuré (clé API refusée).");
      }
      if (e instanceof Anthropic.BadRequestError || e instanceof Anthropic.NotFoundError) {
        console.error("[ai] requête refusée", e.message);
        throw new AIError("CONFIG", "Le service IA a refusé la requête (modèle ou paramètres invalides).");
      }
      console.error("[ai] indisponible", e);
      throw new AIError("UNAVAILABLE", "Le service IA est momentanément indisponible. Tes crédits n'ont pas été débités.");
    }
  }
}

/** Fournisseur générique compatible avec l'API « chat completions » (OpenAI, Mistral, Groq, vLLM, Ollama…). */
class OpenAICompatibleProvider implements AIProvider {
  id = "openai-compatible" as const;
  model = env.aiModel;

  async complete(req: CompletionRequest): Promise<string> {
    const ctrl = new AbortController();
    const timer = setTimeout(() => ctrl.abort(), env.aiTimeoutMs);
    try {
      const res = await fetch(`${env.aiBaseUrl.replace(/\/$/, "")}/chat/completions`, {
        method: "POST",
        signal: ctrl.signal,
        headers: { "Content-Type": "application/json", Authorization: `Bearer ${env.aiApiKey}` },
        body: JSON.stringify({
          model: this.model,
          max_tokens: req.maxTokens,
          messages: [{ role: "system", content: req.system }, ...req.messages],
          ...(req.json ? { response_format: { type: "json_object" } } : {}),
        }),
      });
      if (res.status === 429) throw new AIError("RATE_LIMITED", "Le service IA est très sollicité. Réessaie dans un instant.");
      if (res.status === 401 || res.status === 403) throw new AIError("CONFIG", "Le service IA est mal configuré (clé API refusée).");
      if (!res.ok) throw new AIError("UNAVAILABLE", `Service IA indisponible (HTTP ${res.status}).`);
      const data = await res.json();
      const text = data?.choices?.[0]?.message?.content;
      if (typeof text !== "string" || !text.trim()) throw new AIError("INVALID_OUTPUT", "Réponse vide du modèle.");
      return text.trim();
    } catch (e) {
      if (e instanceof AIError) throw e;
      throw new AIError("UNAVAILABLE", "Le service IA est momentanément indisponible. Tes crédits n'ont pas été débités.");
    } finally {
      clearTimeout(timer);
    }
  }
}

class MockProvider implements AIProvider {
  id = "mock" as const;
  model = "demo";
  async complete(): Promise<string> {
    throw new AIError("CONFIG", "Le mode démonstration n'utilise pas de modèle textuel.");
  }
}

let cached: AIProvider | null = null;

/** Sélection du fournisseur : Claude (Anthropic) par défaut ; autre fournisseur si AI_PROVIDER le demande ; démonstration sans clé. */
export function getProvider(): AIProvider {
  if (cached) return cached;
  const p = env.aiProvider;
  if (p === "mock" || p === "demo") cached = new MockProvider();
  else if (p === "openai-compatible") {
    if (!env.aiBaseUrl || !env.aiModel || !env.aiApiKey) {
      console.warn("[ai] AI_PROVIDER=openai-compatible mais AI_BASE_URL / AI_MODEL / AI_API_KEY manquants : mode démonstration.");
      cached = new MockProvider();
    } else cached = new OpenAICompatibleProvider();
  } else if (env.aiApiKey) cached = new AnthropicProvider(); // Claude : fournisseur par défaut
  else {
    console.warn("[ai] Claude est le fournisseur par défaut mais AI_API_KEY (ou ANTHROPIC_API_KEY) est absente : mode démonstration.");
    cached = new MockProvider();
  }
  return cached;
}

export function aiStatus() {
  const p = getProvider();
  return { provider: p.id, model: p.model, demo: p.id === "mock" };
}
