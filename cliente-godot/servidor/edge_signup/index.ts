import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Método inválido" }, 405);
  let body: Record<string, unknown>;
  try { body = await req.json(); } catch { return json({ error: "JSON inválido" }, 400); }
  const username = String(body.username ?? "").trim().toLowerCase();
  const password = String(body.password ?? "");
  if (!/^[a-z0-9_]{3,16}$/.test(username)) return json({ error: "Usuário: 3 a 16 letras minúsculas, números ou _" }, 400);
  if (password.length < 6 || password.length > 72) return json({ error: "Senha: mínimo de 6 caracteres" }, 400);

  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
    auth: { persistSession: false },
  });
  const { error } = await admin.auth.admin.createUser({
    email: `${username}@jogadores.reinosdeaurora.app`,
    password,
    email_confirm: true,
    user_metadata: { username },
  });
  if (error) {
    const dup = /already|registered|exists/i.test(error.message);
    return json({ error: dup ? "Esse usuário já existe" : "Não foi possível criar a conta" }, dup ? 409 : 500);
  }
  return json({ ok: true });
});
