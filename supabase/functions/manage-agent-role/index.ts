import { createClient } from "npm:@supabase/supabase-js@2.112.3";
import { corsHeaders as supabaseCorsHeaders } from "npm:@supabase/supabase-js@2.112.3/cors";

const TARGET_AGENT_EMAIL = "kenawe@crispychicken.rest";
const ADMIN_EMAIL = "info.uae@crispychicken.rest";
const ALLOWED_ORIGIN = "https://crispychicken0.github.io";

const corsHeaders = {
  ...supabaseCorsHeaders,
  "Access-Control-Allow-Origin": ALLOWED_ORIGIN,
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Vary": "Origin",
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return json({ error: "Method not allowed" }, 405);
  }

  const origin = req.headers.get("origin");
  if (origin && origin !== ALLOWED_ORIGIN) {
    return json({ error: "Origin not allowed" }, 403);
  }

  const authHeader = req.headers.get("Authorization") ?? "";
  const match = authHeader.match(/^Bearer\\s+(.+)$/i);
  if (!match) return json({ error: "Missing bearer token" }, 401);

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    return json({ error: "Required server configuration is missing" }, 500);
  }

  const authClient = createClient(supabaseUrl, anonKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const { data: authData, error: authError } = await authClient.auth.getUser(match[1]);
  if (authError || !authData.user) {
    return json({ error: "Invalid or expired session" }, 401);
  }

  const caller = authData.user;
  if (
    caller.email?.toLowerCase() !== ADMIN_EMAIL ||
    caller.app_metadata?.role !== "admin"
  ) {
    return json({ error: "Administrator access required" }, 403);
  }

  let body: { targetEmail?: unknown };
  try {
    body = await req.json();
  } catch {
    return json({ error: "Invalid JSON body" }, 400);
  }

  if (typeof body.targetEmail !== "string") {
    return json({ error: "targetEmail is required" }, 400);
  }
  const targetEmail = body.targetEmail.trim().toLowerCase();
  if (targetEmail !== TARGET_AGENT_EMAIL) {
    return json({ error: "Only the approved single agent account can be activated" }, 403);
  }

  const adminClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });

  const { data: usersData, error: listError } =
    await adminClient.auth.admin.listUsers({ page: 1, perPage: 1000 });
  if (listError) return json({ error: "Could not locate target account" }, 500);

  const target = usersData.users.find(
    (user) => user.email?.toLowerCase() === targetEmail,
  );
  if (!target) {
    return json({ error: "Target account does not exist yet" }, 404);
  }
  if (target.id === caller.id || target.email?.toLowerCase() === ADMIN_EMAIL) {
    return json({ error: "Administrator account cannot be changed" }, 403);
  }

  const { data: updatedData, error: updateError } =
    await adminClient.auth.admin.updateUserById(target.id, {
      app_metadata: { ...target.app_metadata, role: "agent" },
    });
  if (updateError || !updatedData.user) {
    return json({ error: "Could not assign agent role" }, 500);
  }

  return json({
    success: true,
    email: updatedData.user.email,
    userId: updatedData.user.id,
    role: updatedData.user.app_metadata?.role,
  });
});
