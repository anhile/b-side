import { installPattern, isOpen, json, type Env } from "../../lib/env.js";
import * as limits from "../../lib/limits.js";

/// Whether vibes can be made now, and how many a Mac gets a month, so the
/// app can say so in Settings. With the Mac's install ID in the
/// X-BSide-Install header, also how many it has left this month.
export const onRequestGet: PagesFunction<Env> = async ({ request, env, waitUntil }) => {
  waitUntil(limits.clean(env).catch(() => {}));
  const vibes = isOpen(env) && (await limits.budgetLeft(env).catch(() => false));
  const install = request.headers.get("X-BSide-Install") ?? "";
  const left = vibes && installPattern.test(install)
    ? await limits.vibesLeft(env, install.toLowerCase()).catch(() => undefined)
    : undefined;
  return json({ vibes, perMonth: limits.installMonthly(env), left });
};
