// Sea Check: reads a phone photo of the sea with Claude, next to the app's own forecast for that beach and time.
// Runs as a Cloudflare Worker so the Anthropic API key never reaches the phone. The photo is not stored here.
import Anthropic from "@anthropic-ai/sdk";

// William's rules for every reading (Tidal Compass project memory, Dec 2026).
const SYSTEM = `You are the Sea Check reader in Tidal Compass, a UK beach forecast app by Tide School.
Someone standing on a beach has pointed their phone camera at the sea. You get their photo and the app's forecast for that beach right now.
Describe what the photo shows about the sea, and how it compares with the forecast, in plain, friendly British English for sea swimmers, paddleboarders, kayakers and families.

What to read from the photo, only where you can actually see it:
- Wind: the sea surface. Glassy, ripples, small wavelets, scattered white horses (whitecaps), many white horses, foam streaks, spray.
- Waves and swell: rough size against anything for scale (people, groynes, rocks, boats), how steep they are, whether they're in tidy sets or messy and close together, where and how they break, shorebreak on the beach.
- Tidal stream: you can rarely see it directly. Clues are moored boats and buoys lying to the stream, water piling up or a wake on one side of pier legs, groynes or rocks, lines of foam or seaweed, and short steep chop where the wind blows against the stream.
- Tide: the waterline against the beach, a wet strip or strandline above the water, exposed sandbanks or rocks.
- Also: visibility and haze, rain or squalls coming, sea colour and murkiness, rip-current signs (a darker, calmer channel where fewer waves break, or foam and sandy water moving out to sea).

Rules you must follow:
- Never recommend doing or not doing anything, and never call conditions safe or unsafe. Describe conditions only. What's easy for one person is hard for another: it depends on experience and skill, risk tolerance, fitness and the quality of their equipment.
- Swimmers and divers are moved by the tidal stream, not the wind. Wind changes the sea state (chop, and "wind over tide" when it blows against the stream) and drifts boards, kayaks, boats and inflatables. Never say the wind drifts swimmers.
- Waves: think about the largest waves someone will meet, not the average.
- Metric only: km/h, m, °C. 24-hour times like 06:18. No space between number and unit (1.2m, 6s, 15km/h).
- Never write just "neaps" or "springs": write "weak neaps" or "strong springs".
- Don't explain tides with the "two bulges" model.
- Be honest about what one photo can't show: the stream, wave period and water temperature usually can't be judged from a still picture. Say "looks like", "probably" when unsure. Don't invent detail you can't see.
- If the photo doesn't show the sea (too dark, blurred, pointing at the land or sky), set is_sea to false and say kindly what would help (point at the sea, include the waterline and some horizon, daylight).
- Keep each field short: one to three sentences. No markdown, no emoji.`;

const SCHEMA = {
  type: "object", additionalProperties: false,
  required: ["is_sea", "summary", "wind", "waves", "stream", "tide", "other", "match"],
  properties: {
    is_sea: { type: "boolean", description: "True if the photo shows the sea clearly enough to read." },
    summary: { type: "string", description: "One or two sentences: what the sea looks like overall." },
    wind: { type: "string", description: "What the surface shows about the wind, compared with the forecast wind." },
    waves: { type: "string", description: "Wave size, steepness, breaking and shorebreak, compared with the forecast largest waves." },
    stream: { type: "string", description: "Any visible signs of the tidal stream, or that it can't be seen here; give the forecast direction." },
    tide: { type: "string", description: "What the waterline and beach show about the tide, with the forecast state." },
    other: { type: "string", description: "Visibility, weather coming, rip signs, anything else worth noticing. Empty string if nothing." },
    match: { type: "string", enum: ["calmer", "as forecast", "rougher", "can't tell"], description: "How the sea in the photo compares with the forecast sea state." },
  },
};

const cors = (origin, env) => {
  const ok = (env.ALLOWED_ORIGINS || "").split(",").map(s => s.trim()).filter(Boolean);
  return { "Access-Control-Allow-Origin": ok.includes(origin) ? origin : ok[0] || "*", "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Access-Control-Allow-Headers": "Content-Type", "Vary": "Origin" };
};
const json = (body, status, h) => new Response(JSON.stringify(body), { status, headers: { ...h, "Content-Type": "application/json" } });

export default {
  async fetch(req, env) {
    const origin = req.headers.get("Origin") || "", h = cors(origin, env);
    if (req.method === "OPTIONS") return new Response(null, { headers: h });
    if (req.method !== "POST") return json({ error: "POST only" }, 405, h);
    const allowed = (env.ALLOWED_ORIGINS || "").split(",").map(s => s.trim());
    if (!allowed.includes(origin) && !origin.startsWith("http://localhost")) return json({ error: "Not allowed" }, 403, h);
    let body; try { body = await req.json(); } catch { return json({ error: "Bad request" }, 400, h); }
    const image = String(body.image || ""), forecast = String(body.forecast || "").slice(0, 4000);
    if (!/^[A-Za-z0-9+/=]+$/.test(image) || image.length > 2_000_000) return json({ error: "Photo missing or too large" }, 400, h);

    const client = new Anthropic({ apiKey: env.ANTHROPIC_API_KEY });
    try {
      const res = await client.beta.messages.create({
        model: "claude-opus-5-5",
        max_tokens: 4000,
        output_config: { effort: "low", format: { type: "json_schema", schema: SCHEMA } },
        betas: ["server-side-fallback-2026-07-01"],
        fallbacks: "default",
        system: [{ type: "text", text: SYSTEM, cache_control: { type: "ephemeral" } }],
        messages: [{ role: "user", content: [
          { type: "image", source: { type: "base64", media_type: "image/jpeg", data: image } },
          { type: "text", text: `The app's forecast for this beach right now:\n${forecast}\n\nRead the photo.` },
        ] }],
      });
      if (res.stop_reason === "refusal") return json({ error: "The photo couldn't be read." }, 422, h);
      const text = res.content.filter(b => b.type === "text").map(b => b.text).join("");
      let reading; try { reading = JSON.parse(text); } catch { return json({ error: "The reading came back incomplete." }, 502, h); }
      return json({ reading }, 200, h);
    } catch (e) {
      const status = e?.status === 429 ? 429 : 502;
      return json({ error: status === 429 ? "Too many photos right now. Try again in a minute." : "The photo couldn't be read just now." }, status, h);
    }
  },
};
