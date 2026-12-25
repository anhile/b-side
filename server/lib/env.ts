/// What wrangler.jsonc, the project's secrets and .dev.vars give a request.
export interface Env {
  DB: D1Database;
  /// The Claude API key; a secret.
  ANTHROPIC_API_KEY?: string;
  /// Only for tests.
  ANTHROPIC_BASE_URL?: string;
  VIBE_MODEL?: string;
  VIBE_EFFORT?: "low" | "medium" | "high";
  /// Dollars per million tokens of VIBE_MODEL, for the budgets.
  VIBE_PRICE_INPUT?: string;
  VIBE_PRICE_OUTPUT?: string;
  /// The owner's switch: vibes are made only while it is "1".
  VIBE_OPEN?: string;
  VIBE_IP_PER_10_MINUTES?: string;
  VIBE_INSTALL_MONTHLY?: string;
  VIBE_DAILY_BUDGET_USD?: string;
  VIBE_MONTHLY_BUDGET_USD?: string;
}

export const isOpen = (env: Env) => env.VIBE_OPEN === "1" && Boolean(env.ANTHROPIC_API_KEY);

export const number = (value: string | undefined, fallback: number) => Number(value ?? "") || fallback;

export const installPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function json(value: unknown, status = 200, retryAfter?: number): Response {
  const headers: Record<string, string> = { "Cache-Control": "no-store" };
  if (retryAfter) headers["Retry-After"] = String(retryAfter);
  return Response.json(value, { status, headers });
}
