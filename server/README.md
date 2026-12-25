# B-Side server

Reads the words of a vibe ("Dota playing", "Грустный вечер, русский рок
90-х") with a language model, for the app's New Vibe sheet. The app turns
the answer into music itself: it checks every artist against YouTube Music
search with the user's own session, so this server never sees their
account.

This server stores nothing about the user:
- The words are not stored.
- The same words and mix are answered from a cache for 7 days. The cache
  key is a hash of the words, and the value is the reading (name, genres,
  artists).
- Limits count by a hash of the address and by a random install ID the
  app makes. Past counters are deleted.

Anthropic, whose model reads the words, has rules of its own: it deletes
requests within 30 days, and may keep flagged ones for up to two years.

Optional: B-Side works without it, with Apple's on-device model. The plan,
limits and costs are in [docs/plans/vibe-server.md](../docs/plans/vibe-server.md).

## Endpoints

- `POST /v1/vibe` with `{"words": "...", "mix": "familiar" | "both" | "new", "install": "<UUID>"}`
  returns `{energy, name, tags, artists, vocals}`.
- `GET /v1/health` returns `{"vibes": true, "perMonth": 100}` when vibes
  can be made. With the install ID in the `X-BSide-Install` header, also
  `"left"`: how many of this month's vibes that Mac still has.

## Limits

The numbers are in `wrangler.jsonc`:
- `VIBE_IP_PER_10_MINUTES`, 10.
- `VIBE_INSTALL_MONTHLY`, 10.
- `VIBE_DAILY_BUDGET_USD`, 1, and `VIBE_MONTHLY_BUDGET_USD`, 20. They are
  counted from the tokens used and `VIBE_PRICE_INPUT` and
  `VIBE_PRICE_OUTPUT`, dollars per million tokens: change these with the
  model.
- `VIBE_OPEN`: vibes are made only while it is `1`.

- `VIBE_MODEL` and `VIBE_EFFORT`: a Claude model, and how much it thinks
  before it answers.

Set a spend limit on the key's workspace in the Claude Console too: it
holds when this server is wrong.

## Run your own

It is a Cloudflare Pages project with a D1 database, and fits the free
plan. In this folder, after `npm install`:

1. `npx wrangler login`
2. `npx wrangler d1 create b-side-limits`, and put its ID in
   `wrangler.jsonc`.
3. `npx wrangler d1 migrations apply b-side-limits --remote`
4. `npx wrangler pages project create b-side-api --production-branch main`
5. `npx wrangler pages secret put ANTHROPIC_API_KEY`, with a Claude API key.
6. `npm run deploy`
7. In B-Side: Settings → Vibes → server address.

A push does not deploy the server; `npm run deploy` does.

## Running it locally

`npm test` checks the limits, the cache and the budget in Cloudflare's
runtime with a made-up model, without a key.

`npm run dev` serves the API on http://localhost:3000 with a local
database. It needs `ANTHROPIC_API_KEY` in `.dev.vars` (see
`.dev.vars.example`). Point B-Side at it in Settings → Vibes, or launch it
with `-vibeServerURL http://localhost:3000`.

## Comparing models

`npm run compare` reads 15 prompts in three languages and checks every
artist against YouTube Music search. It needs `ANTHROPIC_API_KEY` in
`.dev.vars`. `MODELS` names what to compare, each with an effort:
`MODELS=claude-haiku-5-5:low,claude-sonnet-5-6:low npm run compare`.
Results go to `results/`.
