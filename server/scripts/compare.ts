// Compares models for reading vibe words: how many of the artists each one
// names does YouTube Music search confirm, how fast, and at what cost.
// Run: npm run compare (needs ANTHROPIC_API_KEY in .dev.vars). MODELS
// lists others, each with an effort: "claude-sonnet-5-6:low".
import { writeFile } from "node:fs/promises";
import { claude, read, type Effort, type ReadResult } from "../lib/reading.js";
import { credits, searchSongs } from "./youtube.js";

const models = (process.env.MODELS ?? "claude-haiku-5-5:low,claude-haiku-5-5:medium").split(",");
const client = claude();

const prompts = [
  "Rainy Sunday morning, slow jazz, no vocals",
  "Driving at night through a neon city",
  "Focus for coding, no lyrics, not boring",
  "Dota playing",
  "Leg day at the gym",
  "Falling asleep after a long day",
  "Summer road trip with friends, 2000s indie",
  "Готовлю ужин с друзьями, что-то весёлое и русское",
  "Грустный вечер, русский рок 90-х",
  "Утро понедельника, нужен заряд бодрости",
  "Как в старом советском кино",
  "Ночная прогулка по Питеру",
  "Fiesta en la playa al atardecer",
  "Domingo tranquilo con café",
  "Entrenando para un maratón",
];

// Dollars per million tokens, platform.claude.com/docs/en/about-claude/pricing.
const prices: Record<string, { input: number; output: number }> = {
  "claude-haiku-5-5": { input: 0.1, output: 0.5 },
  "claude-sonnet-5-6": { input: 2, output: 10 },
};

/// Undefined when the search itself failed. YouTube Music answers 403 after
/// many searches in a row; the first failure stops the rest.
const confirmedCache = new Map<string, Promise<boolean | undefined>>();
let searchFailure: string | undefined;
async function search(artist: string): Promise<boolean | undefined> {
  if (searchFailure) return undefined;
  try {
    return (await searchSongs(artist)).some((song) => credits(song, artist));
  } catch (error) {
    searchFailure ??= String(error);
    return undefined;
  }
}
function confirmed(artist: string): Promise<boolean | undefined> {
  const key = artist.toLowerCase();
  if (!confirmedCache.has(key)) {
    confirmedCache.set(key, search(artist));
  }
  return confirmedCache.get(key)!;
}

interface Row { model: string; prompt: string; result?: ReadResult; error?: string; found: (boolean | undefined)[] }

const rows: Row[] = [];
for (const prompt of prompts) {
  const results = await Promise.all(models.map(async (model): Promise<Row> => {
    try {
      const [name, effort = "low"] = model.split(":");
      const result = await read(client, prompt, "both", name, effort as Effort);
      const found = await Promise.all(result.reading.artists.map(confirmed));
      return { model, prompt, result, found };
    } catch (error) {
      return { model, prompt, error: String(error).slice(0, 160), found: [] };
    }
  }));
  rows.push(...results);
  process.stdout.write(".");
}
console.log();

const lines: string[] = [`# Vibe reading: model comparison`, ``, `Run ${new Date().toISOString()}, ${prompts.length} prompts, mix "both".`, ``,
  `| Model | Artists confirmed | Failed answers | Median time | Slowest | Cost per vibe |`, `|---|---|---|---|---|---|`];
for (const model of models) {
  const mine = rows.filter((row) => row.model === model);
  const ok = mine.filter((row) => row.result);
  const named = ok.reduce((sum, row) => sum + row.found.filter((f) => f !== undefined).length, 0);
  const found = ok.reduce((sum, row) => sum + row.found.filter(Boolean).length, 0);
  const times = ok.map((row) => row.result!.milliseconds).sort((a, b) => a - b);
  const p = prices[model.split(":")[0]] ?? { input: 0, output: 0 };
  const cost = ok.reduce((sum, row) => sum + row.result!.inputTokens * p.input + row.result!.outputTokens * p.output, 0) / 1e6 / Math.max(ok.length, 1);
  lines.push(`| ${model} | ${named ? `${found}/${named} (${Math.round((100 * found) / named)}%)` : "not checked"} | ${mine.length - ok.length} | ${((times[Math.floor(times.length / 2)] ?? 0) / 1000).toFixed(1)} s | ${((times.at(-1) ?? 0) / 1000).toFixed(1)} s | $${cost.toFixed(5)} |`);
}
lines.push(``, `Artists marked ✗ were not credited on any song search returned for them.`, ``);
if (searchFailure) lines.push(`Not every artist was checked: ${searchFailure}. Those are marked "?".`, ``);
for (const prompt of prompts) {
  lines.push(`## ${prompt}`, ``);
  for (const row of rows.filter((r) => r.prompt === prompt)) {
    if (!row.result) { lines.push(`- **${row.model}**: failed: ${row.error}`); continue; }
    const r = row.result.reading;
    const artists = r.artists.map((artist, i) => (row.found[i] ? artist : `${artist} ${row.found[i] === undefined ? "?" : "✗"}`)).join(", ");
    lines.push(`- **${row.model}** — ${r.name} · energy ${r.energy} · ${r.vocals} · ${r.tags.join(", ")} · ${artists}`);
  }
  lines.push(``);
}
const file = `results/compare-${new Date().toISOString().slice(0, 10)}.md`;
await writeFile(file, lines.join("\n"));
console.log(lines.slice(0, 6 + models.length).join("\n"));
console.log(`\nAll answers: server/${file}`);
