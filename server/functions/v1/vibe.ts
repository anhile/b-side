import Anthropic from "@anthropic-ai/sdk";
import { installPattern, isOpen, json, number, type Env } from "../../lib/env.js";
import * as limits from "../../lib/limits.js";
import { claude, maxWords, read, Unreadable, type Mix } from "../../lib/reading.js";

const mixes: Mix[] = ["familiar", "both", "new"];

/// POST {words, mix, install} → {name, energy, tags, artists, vocals}.
/// The words are not stored. Limits: per address, per install a month, and
/// a daily and a monthly budget for everyone. A limit on the provider's
/// side stands behind them.
export const onRequestPost: PagesFunction<Env> = async ({ request, env, waitUntil }) => {
  if (!isOpen(env)) return json({ error: "Vibes are not open.", reason: "closed" }, 503);

  let body: { words?: unknown; mix?: unknown; install?: unknown } | null;
  try {
    body = await request.json();
  } catch {
    return json({ error: "The body must be JSON." }, 400);
  }
  const words = typeof body?.words === "string" ? body.words.trim() : "";
  const mix = mixes.includes(body?.mix as Mix) ? (body?.mix as Mix) : "both";
  const install = typeof body?.install === "string" && installPattern.test(body.install) ? body.install.toLowerCase() : "";
  if (!words || words.length > maxWords) return json({ error: `Words must be 1 to ${maxWords} characters.` }, 400);
  if (!install) return json({ error: "An install ID (a UUID) is needed." }, 400);

  waitUntil(limits.clean(env).catch((error) => console.error("vibe: cleaning failed", String(error))));

  try {
    const address = await limits.allowAddress(env, request.headers.get("CF-Connecting-IP") ?? "unknown");
    if (!address.ok) return json({ error: "Too many requests. Try again in a few minutes.", reason: "address" }, 429, address.retryAfter);

    const hit = await limits.cached(env, words, mix);
    if (hit) return json(hit);

    if (!(await limits.budgetLeft(env))) return json({ error: "Vibes are resting until tomorrow.", reason: "budget" }, 503, 3600);
    if (!(await limits.takeVibe(env, install))) {
      return json({ error: `This Mac has made its ${limits.installMonthly(env)} vibes this month.`, reason: "install" }, 429, limits.untilNextMonth());
    }
  } catch (error) {
    // Without the counters nothing is read: the budget comes first.
    console.error("vibe: the counters failed", String(error));
    return json({ error: "Vibes are resting. Try again later.", reason: "storage" }, 503, 3600);
  }

  // Goes on if the app hangs up, so what was spent is always counted.
  const answer = make(env, words, mix, install);
  waitUntil(answer);
  return answer;
};

async function make(env: Env, words: string, mix: Mix, install: string): Promise<Response> {
  let result;
  try {
    result = await read(claude(env.ANTHROPIC_API_KEY, env.ANTHROPIC_BASE_URL), words, mix,
      env.VIBE_MODEL || "claude-haiku-5-5", env.VIBE_EFFORT || "low");
  } catch (error) {
    // Never the API's own message: it may quote the request.
    console.error("vibe: reading failed", error instanceof Unreadable ? error.message
      : error instanceof Anthropic.APIError ? `${error.name} ${error.status ?? ""}` : "unknown");
    await limits.returnVibe(env, install).catch(() => {});
    if (error instanceof Unreadable) await limits.addSpend(env, dollars(env, error)).catch(() => {});
    return json({ error: "The words could not be read. Try again later.", reason: "model" }, 502);
  }
  // Not the moment: it retells the words, which are not kept.
  const { moment: _, ...reading } = result.reading;
  await Promise.all([limits.addSpend(env, dollars(env, result)), limits.remember(env, words, mix, reading)])
    .catch((error) => console.error("vibe: bookkeeping failed", String(error)));
  return json(reading);
}

/// Unknown prices count as the dearest model tried, so the budgets err on
/// the safe side.
function dollars(env: Env, used: { inputTokens: number; outputTokens: number }): number {
  return (used.inputTokens * number(env.VIBE_PRICE_INPUT, 1) + used.outputTokens * number(env.VIBE_PRICE_OUTPUT, 5)) / 1e6;
}
