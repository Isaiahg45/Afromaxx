import { createClient } from "npm:@supabase/supabase-js@2";
import { SYSTEM_PROMPT, userPrompt } from "./prompt.ts";
import { parsePlan, parseProfile } from "./validate.ts";

const DAILY_LIMIT = 5;

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false, autoRefreshToken: false } },
);

const json = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method !== "POST") return json(405, { error: "Method not allowed." });

  try {
    const token = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
    const { data: { user } } = await supabase.auth.getUser(token);
    if (!user) return json(401, { error: "Please log in to build your plan." });

    const profile = parseProfile(await req.json().catch(() => null));
    if (!profile) return json(400, { error: "Please check your answers and try again." });

    const since = new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString();
    const { count, error: countError } = await supabase
      .from("plan_requests")
      .select("id", { count: "exact", head: true })
      .eq("user_id", user.id)
      .gte("created_at", since);
    if (countError) throw countError;
    if ((count ?? 0) >= DAILY_LIMIT) {
      return json(429, { error: "You've made a few plans today. Please try again tomorrow." });
    }
    const { error: insertError } = await supabase.from("plan_requests").insert({ user_id: user.id });
    if (insertError) throw insertError;

    const response = await fetch("https://api.openai.com/v1/chat/completions", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${Deno.env.get("OPENAI_API_KEY")}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: "gpt-4o",
        max_tokens: 6000,
        temperature: 0.5,
        response_format: { type: "json_object" },
        messages: [
          { role: "system", content: SYSTEM_PROMPT },
          { role: "user", content: userPrompt(profile) },
        ],
      }),
    });
    if (!response.ok) throw new Error(`OpenAI returned ${response.status}: ${await response.text()}`);

    const completion = await response.json();
    const plan = parsePlan(completion.choices?.[0]?.message?.content ?? "");
    if (!plan) throw new Error("The model returned an incomplete plan");
    return json(200, plan);
  } catch (error) {
    console.error("generate-plan failed:", error);
    return json(500, { error: "Could not build your plan. Please try again." });
  }
});
