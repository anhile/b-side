import { number, type Env } from "./env.js";
import type { Mix, Reading } from "./reading.js";

// Counters and cached readings live in D1 (migrations/). Every number
// comes from the environment; the defaults are the ones decided in
// docs/plans/vibe-server.md, section 8.
export const installMonthly = (env: Env) => number(env.VIBE_INSTALL_MONTHLY, 10);
const window = 600; // seconds
const day = 24 * 3600;
const cacheDays = 7;

const now = () => Math.floor(Date.now() / 1000);
const thisMonth = () => new Date().toISOString().slice(0, 7);
const today = () => new Date().toISOString().slice(0, 10);

/// Adds one to a counter unless it is at its limit. One statement, so two
/// requests at once cannot both take the last place; a refusal writes
/// nothing, so a flood does not eat D1's daily writes.
async function take(env: Env, key: string, limit: number, expires: number): Promise<boolean> {
  const row = await env.DB.prepare(
    `INSERT INTO counters (key, value, expires) VALUES (?1, 1, ?2)
     ON CONFLICT (key) DO UPDATE SET value = value + 1 WHERE value < ?3
     RETURNING value`).bind(key, expires, limit).first();
  return row !== null;
}

/// Ten requests per ten minutes from one address, cached answers included:
/// the cheapest line against a script.
export async function allowAddress(env: Env, ip: string): Promise<{ ok: boolean; retryAfter: number }> {
  const start = Math.floor(now() / window) * window;
  // A hash, not the address: nothing about the user is kept.
  const key = `ip:${(await hash(`b-side:${ip}`)).slice(0, 32)}:${start}`;
  const ok = await take(env, key, number(env.VIBE_IP_PER_10_MINUTES, 10), start + window);
  return { ok, retryAfter: Math.max(1, start + window - now()) };
}

const installKey = (install: string) => `install:${install}:${thisMonth()}`;

/// Takes one of the install's vibes for this month; false when they are
/// used up. Given back by `returnVibe` when the model fails.
export const takeVibe = (env: Env, install: string) =>
  take(env, installKey(install), installMonthly(env), now() + untilNextMonth());

export async function returnVibe(env: Env, install: string): Promise<void> {
  await env.DB.prepare("UPDATE counters SET value = value - 1 WHERE key = ?1 AND value > 0").bind(installKey(install)).run();
}

/// How many of this month's vibes the install still has.
export async function vibesLeft(env: Env, install: string): Promise<number> {
  const used = await env.DB.prepare("SELECT value FROM counters WHERE key = ?1").bind(installKey(install)).first<number>("value");
  return Math.max(0, installMonthly(env) - (used ?? 0));
}

/// Seconds until the first day of next month, for Retry-After.
export function untilNextMonth(): number {
  const date = new Date();
  return Math.ceil((Date.UTC(date.getUTCFullYear(), date.getUTCMonth() + 1, 1) - date.getTime()) / 1000);
}

// Spend is kept in millionths of a dollar, so it stays an integer: once
// for the day and once for the month.
export async function budgetLeft(env: Env): Promise<boolean> {
  const { results } = await env.DB.prepare("SELECT key, value FROM counters WHERE key IN (?1, ?2)")
    .bind(`spend:${today()}`, `spend:${thisMonth()}`).all<{ key: string; value: number }>();
  const spent = (key: string) => results.find((row) => row.key === `spend:${key}`)?.value ?? 0;
  return spent(today()) < number(env.VIBE_DAILY_BUDGET_USD, 1) * 1e6
    && spent(thisMonth()) < number(env.VIBE_MONTHLY_BUDGET_USD, 20) * 1e6;
}

export async function addSpend(env: Env, dollars: number): Promise<void> {
  const add = env.DB.prepare(
    `INSERT INTO counters (key, value, expires) VALUES (?1, ?2, ?3)
     ON CONFLICT (key) DO UPDATE SET value = value + excluded.value`);
  const spent = Math.ceil(dollars * 1e6);
  await env.DB.batch([
    add.bind(`spend:${today()}`, spent, now() + 3 * day),
    add.bind(`spend:${thisMonth()}`, spent, now() + untilNextMonth()),
  ]);
}

/// The reading for the same words and mix, kept 7 days. The key is a hash:
/// the words themselves are not stored.
const cacheKey = (words: string, mix: Mix) =>
  hash(`${mix}\n${words.normalize("NFC").toLowerCase().replace(/\s+/g, " ").trim()}`);

export async function cached(env: Env, words: string, mix: Mix): Promise<Omit<Reading, "moment"> | null> {
  const reading = await env.DB.prepare("SELECT reading FROM readings WHERE key = ?1 AND expires > ?2")
    .bind(await cacheKey(words, mix), now()).first<string>("reading");
  return reading ? JSON.parse(reading) : null;
}

export async function remember(env: Env, words: string, mix: Mix, reading: Omit<Reading, "moment">): Promise<void> {
  await env.DB.prepare("INSERT OR REPLACE INTO readings (key, reading, expires) VALUES (?1, ?2, ?3)")
    .bind(await cacheKey(words, mix), JSON.stringify(reading), now() + cacheDays * day).run();
}

/// D1 does not expire rows itself; every request clears what is past.
export async function clean(env: Env): Promise<void> {
  await env.DB.batch(["counters", "readings"].map((table) =>
    env.DB.prepare(`DELETE FROM ${table} WHERE expires <= ?1`).bind(now())));
}

async function hash(text: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
  return [...new Uint8Array(digest)].map((byte) => byte.toString(16).padStart(2, "0")).join("");
}
