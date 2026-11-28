import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, content-type" };

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") return new Response(null, { headers: cors });
  if (request.method !== "POST") return new Response("Method not allowed", { status: 405, headers: cors });
  const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: request.headers.get("Authorization") ?? "" } }
  });
  const { data: auth } = await supabase.auth.getUser();
  if (!auth?.user) return new Response(JSON.stringify({ error: "Authentication required" }), { status: 401, headers: cors });
  const { session_id } = await request.json();
  if (!session_id) return new Response(JSON.stringify({ error: "session_id required" }), { status: 400, headers: cors });

  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data: session, error } = await admin.from("play_sessions")
    .select("id,user_id,started_at,last_heartbeat_at,verified_seconds,rewarded,expires_at")
    .eq("id", session_id).eq("user_id", auth.user.id).maybeSingle();
  if (error || !session) return new Response(JSON.stringify({ error: "Invalid session" }), { status: 404, headers: cors });
  if (session.rewarded) return new Response(JSON.stringify({ awarded: true, verified_seconds: session.verified_seconds }), { headers: { ...cors, "Content-Type": "application/json" } });

  const now = Date.now();
  const started = Date.parse(session.started_at);
  const verifiedSeconds = Math.max(0, Math.min(3600, Math.floor((now - started) / 1000)));
  await admin.from("play_sessions").update({
    verified_seconds: verifiedSeconds,
    last_heartbeat_at: new Date(now).toISOString()
  }).eq("id", session_id);

  let awarded = false;
  if (verifiedSeconds >= 120) {
    const { data } = await admin.rpc("award_verified_play", { session_id });
    awarded = Number(data ?? 0) > 0;
  }
  return new Response(JSON.stringify({ awarded, verified_seconds: verifiedSeconds }), {
    headers: { ...cors, "Content-Type": "application/json" }
  });
});
