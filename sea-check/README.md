# Sea Check server

A tiny Cloudflare Worker that reads a phone photo of the sea with Claude (Anthropic API, model `claude-opus-5-5`)
and compares it with the app's forecast. The app on the phone sends the photo here; the API key stays here.
The photo is not stored by this Worker.

## Cost
About 2 to 3p per photo with Claude Opus 5.5 (one ~1,300px photo plus the forecast in, a short reading out).
Set a monthly spend limit in the Claude Console so it can't run away.

## Set up (once, on the Mac)
1. Claude Console account for the API (separate from claude.ai): https://platform.claude.com — add a payment method,
   set a monthly limit under Limits, and create an API key.
2. Free Cloudflare account: https://dash.cloudflare.com/sign-up
3. In Terminal:
   ```
   cd tidal-compass-deal/sea-check
   npm install
   npx wrangler login
   npx wrangler secret put ANTHROPIC_API_KEY     # paste the key when asked
   npx wrangler deploy
   ```
4. Wrangler prints the Worker address, like `https://tidal-compass-sea-check.<name>.workers.dev`.
   Put it in `SEA_CHECK_URL` near the top of the Sea Check section in `app.js` (or send it to Claude).
