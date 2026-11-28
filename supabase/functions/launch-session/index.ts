import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, content-type" };

function b64url(input: string) {
  return btoa(input).replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");
}

async function sign(payload: object, secret: string) {
  const header = b64url(JSON.stringify({ alg: "HS256", typ: "JWT" }));
  const body = b64url(JSON.stringify(payload));
  const key = await crypto.subtle.importKey("raw", new TextEncoder().encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const signature = new Uint8Array(await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(`${header}.${body}`)));
  let binary = "";
  for (const byte of signature) binary += String.fromCharCode(byte);
  return `${header}.${body}.${b64url(binary)}`;
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") return new Response(null, { headers: cors });
  if (request.method !== "POST") return new Response("Method not allowed", { status: 405, headers: cors });
  const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: request.headers.get("Authorization") ?? "" } }
  });
  const { data: auth } = await supabase.auth.getUser();
  if (!auth?.user) return new Response(JSON.stringify({ error: "Authentication required" }), { status: 401, headers: cors });
  const body = await request.json();
  const placeId = typeof body.place_id === "string" ? body.place_id : null;
  const mode = body.mode === "edit" ? "edit" : "play";
  if (!placeId) return new Response(JSON.stringify({ error: "place_id required" }), { status: 400, headers: cors });

  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data: session, error } = await admin.from("play_sessions").insert({
    user_id: auth.user.id, place_id: placeId
  }).select("id").single();
  if (error) return new Response(JSON.stringify({ error: error.message }), { status: 400, headers: cors });

  const now = Math.floor(Date.now() / 1000);
  const token = await sign({
    sub: auth.user.id, sid: session.id, pid: placeId, mode,
    iat: now, exp: now + 300
  }, Deno.env.get("LAUNCH_TOKEN_SECRET") ?? Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  return new Response(JSON.stringify({ launch_token: token, session_id: session.id, place_id: placeId, mode, expires_in: 300 }), {
    headers: { ...cors, "Content-Type": "application/json" }
  });
});
