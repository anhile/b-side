import Anthropic from "@anthropic-ai/sdk";

/// What the words of a vibe mean: the same fields as VibeMaker.Reading in
/// the app, which checks every artist against YouTube Music search itself.
export interface Reading {
  moment: string;
  energy: number;
  name: string;
  tags: string[];
  artists: string[];
  vocals: "any" | "with" | "without";
}

const text = (description: string) => ({ type: "string", description });
const list = (description: string) => ({ type: "array", items: { type: "string" }, description });
const properties = {
  moment: text("What the listener is doing or feeling, and the energy and tempo the music needs for it, in one short English sentence"),
  energy: { type: "integer", description: "Energy the music needs, from 1 (still) to 5 (intense)" },
  name: text("A short, warm name for this vibe, two or three words, in the language of the request"),
  tags: list("Two to four music genres or styles a music search understands, in English, such as 'cool jazz', 'synthwave', 'lo-fi hip hop'"),
  artists: list("Four to eight real artists whose music fits the moment and its energy, written exactly as streaming services credit them, in their own script"),
  vocals: { type: "string", enum: ["any", "with", "without"], description: "Whether the songs should have singing" },
};
const schema = { type: "object", properties, required: Object.keys(properties), additionalProperties: false };

export type Mix = "familiar" | "both" | "new";

const mixLine: Record<Mix, string> = {
  familiar: "Prefer well-known artists.",
  both: "Mix well-known artists with lesser-known ones.",
  new: "Prefer lesser-known artists; avoid the most famous names.",
};

// Written first, the moment and energy make the model work out the
// activity before it picks music ("Dota playing" got quiet folk without
// them). No example artists: small models copy them into any answer.
function instructions(mix: Mix): string {
  return [
    "You choose music for a listener who describes a mood, an activity, a moment or a place, in any language.",
    "First work out what they are doing and how much energy the music needs: an activity such as sport, gaming or cleaning needs driving, energetic music; rest and sleep need calm music.",
    "Choose artists from any country; when the words point to a country, a language or a scene, choose artists from there.",
    mixLine[mix],
    "Name only artists you are sure exist, as streaming services credit them. Never name songs.",
    "If the listener asks for no vocals or no lyrics, choose artists who make instrumental music.",
  ].join(" ");
}

export const maxWords = 200;

export interface ReadResult {
  reading: Reading;
  model: string;
  inputTokens: number;
  outputTokens: number;
  milliseconds: number;
}

/// How much the model thinks first: more is slower, and the app waits 10
/// seconds. Chosen by `npm run compare`.
export type Effort = "low" | "medium" | "high";

/// The client the server and the comparison ask with. `baseURL` is for
/// tests.
export const claude = (apiKey?: string, baseURL?: string) =>
  new Anthropic({ apiKey, baseURL, maxRetries: 1, timeout: 12_000 });

/// The model answered, and was paid for it, but not with a reading: it
/// refused, ran out of room, or missed the schema.
export class Unreadable extends Error {
  constructor(reason: string | null, readonly inputTokens: number, readonly outputTokens: number) {
    super(`no reading in the answer (${reason})`);
  }
}

/// Reads the words with the model. Throws when the model fails or its
/// answer does not fit the schema.
export async function read(client: Anthropic, words: string, mix: Mix, model: string, effort: Effort): Promise<ReadResult> {
  const start = Date.now();
  const answer = await client.messages.create({
    model,
    max_tokens: 4000, // thinking counts too
    thinking: { type: "adaptive" },
    system: instructions(mix),
    messages: [{ role: "user", content: words.slice(0, maxWords) }],
    output_config: { effort, format: { type: "json_schema", schema } },
  });
  const inputTokens = answer.usage.input_tokens;
  const outputTokens = answer.usage.output_tokens;
  const text = answer.content.find((block) => block.type === "text")?.text;
  const reading = answer.stop_reason === "end_turn" ? parse(text) : undefined;
  if (!reading) throw new Unreadable(answer.stop_reason, inputTokens, outputTokens);
  return { reading: tidy(reading), model: answer.model, inputTokens, outputTokens, milliseconds: Date.now() - start };
}

/// In rare cases an answer misses the schema, so it is checked here.
function parse(content: string | undefined): Reading | undefined {
  let value: Partial<Reading> | null;
  try {
    value = JSON.parse(content ?? "");
  } catch {
    return undefined;
  }
  const strings = (list: unknown) => Array.isArray(list) && list.every((item) => typeof item === "string");
  const fits = value && typeof value.moment === "string" && typeof value.name === "string" && Number.isFinite(value.energy)
    && strings(value.tags) && strings(value.artists) && ["any", "with", "without"].includes(value.vocals as string);
  return fits ? (value as Reading) : undefined;
}

/// The schema leaves counts and ranges to the description (not every
/// provider takes them in a schema); they are enforced here.
function tidy(reading: Reading): Reading {
  const seen = new Set<string>();
  const artists = reading.artists
    .map((name) => name.trim())
    .filter((name) => name && !seen.has(name.toLowerCase()) && seen.add(name.toLowerCase()));
  return {
    ...reading,
    energy: Math.min(5, Math.max(1, Math.round(reading.energy))),
    tags: reading.tags.map((tag) => tag.trim()).filter(Boolean).slice(0, 4),
    artists: artists.slice(0, 8),
  };
}
