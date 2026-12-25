// Runs the server in Cloudflare's own runtime with a local D1 and a made-up
// model, and checks every limit: `npm test`. Nothing leaves the Mac.
import assert from "node:assert/strict";
import { execFileSync, spawn, type ChildProcess } from "node:child_process";
import { randomUUID } from "node:crypto";
import { mkdtempSync, rmSync } from "node:fs";
import { createServer } from "node:http";
import type { AddressInfo } from "node:net";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { after, before, test } from "node:test";

const port = 8799;
const base = `http://127.0.0.1:${port}`;
const state = mkdtempSync(join(tmpdir(), "b-side-server-"));
const wrangler = "node_modules/.bin/wrangler";
// Without the last one Wrangler would also read .env.local.
const quiet = { ...process.env, WRANGLER_SEND_METRICS: "false", WRANGLER_HIDE_BANNER: "true", CI: "1", CLOUDFLARE_LOAD_DEV_VARS_FROM_DOT_ENV: "false" };

const asked: { key?: string; body: any }[] = [];
const model = createServer(async (request, response) => {
  let text = "";
  for await (const chunk of request) text += chunk;
  const body = JSON.parse(text);
  asked.push({ key: request.headers.authorization, body });
  const words: string = body.messages[0].content;
  if (words === "broken") return void response.writeHead(400, { "Content-Type": "application/json" })
    .end(JSON.stringify({ type: "error", error: { type: "invalid_request_error", message: `bad words: ${words}` } }));
  const reading = { moment: "SECRET MOMENT", energy: 9, name: "Night", tags: ["jazz", " ", "a", "b", "c", "d"], artists: ["Кино", "кино", " ДДТ "], vocals: "any" };
  response.writeHead(200, { "Content-Type": "application/json" }).end(JSON.stringify({
    id: "msg_1", type: "message", role: "assistant", model: "made-up", stop_sequence: null,
    stop_reason: words === "refused" ? "refusal" : "end_turn",
    content: words === "refused" ? [] : [
      { type: "thinking", thinking: "", signature: "x" },
      { type: "text", text: words === "nonsense" ? "hello" : JSON.stringify(reading) },
    ],
    usage: { input_tokens: 500, output_tokens: words === "costly" ? 3_000_000 : 200 },
  }));
});

let server: ChildProcess;
let log = "";

before(async () => {
  await new Promise<void>((done) => model.listen(0, "127.0.0.1", done));
  const { port: modelPort } = model.address() as AddressInfo;
  execFileSync(wrangler, ["d1", "migrations", "apply", "b-side-limits", "--local", "--persist-to", state], { env: quiet, stdio: "pipe" });
  server = spawn(wrangler, ["pages", "dev", "--ip", "127.0.0.1", "--port", String(port), "--persist-to", state,
    "-b", "ANTHROPIC_API_KEY=test", "-b", `ANTHROPIC_BASE_URL=http://127.0.0.1:${modelPort}`, "-b", "VIBE_INSTALL_MONTHLY=3"],
    { env: quiet, stdio: "pipe", detached: true });
  server.stdout!.on("data", (data) => (log += data));
  server.stderr!.on("data", (data) => (log += data));
  for (let i = 0; i < 80; i++) {
    if (await fetch(`${base}/v1/health`).then((r) => r.ok, () => false)) return;
    await new Promise((done) => setTimeout(done, 250));
  }
  throw new Error(`The server did not start:\n${log}`);
});

after(() => {
  if (server?.pid) process.kill(-server.pid);
  model.close();
  rmSync(state, { recursive: true, force: true });
});

let lastAddress = 0;
const address = () => `10.0.0.${++lastAddress}`;
const vibe = (words: unknown, install: unknown = randomUUID(), ip = address(), mix = "both") =>
  fetch(`${base}/v1/vibe`, {
    method: "POST",
    headers: { "Content-Type": "application/json", "CF-Connecting-IP": ip },
    body: JSON.stringify({ words, mix, install }),
  });
const health = async (install = "") =>
  (await fetch(`${base}/v1/health`, { headers: { "X-BSide-Install": install } })).json() as Promise<{ vibes: boolean; perMonth: number; left?: number }>;

test("a reading is tidied, and the moment stays here", async () => {
  const response = await vibe("night drive");
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), { energy: 5, name: "Night", tags: ["jazz", "a", "b", "c"], artists: ["Кино", "ДДТ"], vocals: "any" });
  const { key, body } = asked.at(-1)!;
  assert.equal(key, "Bearer test");
  assert.equal(body.model, "claude-haiku-5-5");
  assert.equal(body.output_config.format.type, "json_schema");
});

test("the same words come from the cache and cost no vibe", async () => {
  const install = randomUUID();
  await vibe("Rainy  Sunday", install);
  const count = asked.length;
  assert.equal((await vibe(" rainy sunday ", install)).status, 200);
  assert.equal(asked.length, count);
  assert.equal((await health(install)).left, 2);
  await vibe("rainy sunday", install, address(), "new");
  assert.equal(asked.length, count + 1);
});

test("bad requests are refused", async () => {
  for (const [words, install] of [["", randomUUID()], ["x".repeat(201), randomUUID()], [7, randomUUID()], ["x", "not-an-id"]]) {
    assert.equal((await vibe(words, install)).status, 400);
  }
  for (const body of ["{", "null"]) assert.equal((await fetch(`${base}/v1/vibe`, { method: "POST", body })).status, 400);
  assert.equal((await fetch(`${base}/v1/vibe`)).status, 404);
  assert.equal((await fetch(`${base}/nothing`)).status, 404);
});

test("an install gets its vibes a month, even all at once", async () => {
  const install = randomUUID();
  const answers = await Promise.all([1, 2, 3, 4, 5, 6].map((n) => vibe(`at once ${n}`, install)));
  assert.deepEqual(answers.map((r) => r.status).sort(), [200, 200, 200, 429, 429, 429]);
  const refused = answers.find((r) => r.status === 429)!;
  assert.ok(Number(refused.headers.get("Retry-After")) > 0);
  assert.equal(((await refused.json()) as { error: string }).error, "This Mac has made its 3 vibes this month.");
  assert.equal((await health(install)).left, 0);
});

test("a failed reading gives its vibe back", async () => {
  const install = randomUUID();
  for (const words of ["broken", "nonsense", "refused"]) assert.equal((await vibe(words, install)).status, 502);
  assert.ok(!log.includes("bad words"), "the API's message is not logged");
  assert.equal((await health(install)).left, 3);
});

test("an address gets ten requests in ten minutes", async () => {
  const ip = address();
  const statuses = [];
  for (let i = 0; i < 11; i++) statuses.push((await vibe("night drive", randomUUID(), ip)).status);
  // A new window may start in the middle of the test.
  assert.ok(statuses.at(-1) === 429 || Date.now() % 600_000 < 20_000, String(statuses));
  assert.equal(statuses.filter((status) => status === 200).length >= 10, true);
});

test("neither the words nor the address are stored or logged", async () => {
  await vibe("very private words", randomUUID(), "203.0.113.77");
  const dump = execFileSync(wrangler, ["d1", "execute", "b-side-limits", "--local", "--persist-to", state, "--json",
    "--command", "SELECT key, reading AS value FROM readings UNION ALL SELECT key, value FROM counters"], { env: quiet, encoding: "utf8" });
  assert.match(dump, /spend:/);
  for (const secret of ["private", "203.0.113.77", "SECRET MOMENT"]) assert.ok(!(dump + log).includes(secret), secret);
});

test("a spent budget rests everyone, the cache aside", async () => {
  assert.equal((await vibe("costly")).status, 200);
  const refused = await vibe("after the budget");
  assert.equal(refused.status, 503);
  assert.equal(((await refused.json()) as { reason: string }).reason, "budget");
  assert.equal((await health()).vibes, false);
  assert.equal((await vibe("night drive")).status, 200);
});
