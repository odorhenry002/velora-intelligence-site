import { createClient } from "https://esm.sh/@supabase/supabase-js@2";\nimport { canonicalizeShopifyQuery, isShopifyAuthorizationDenied, isValidShopifyCallbackFields, SHOP_RE } from "../_shared/shopify-oauth.ts";

const CALLBACK_PATH = "/functions/v1/commerce-connection-callback";
const APP_RETURN_URL = "https://velora-intelligence-site.vercel.app/commerce-integrations.html";
const SHOP_RE = /^[a-z0-9][a-z0-9-]*\.myshopify\.com$/;

function env(name: string): string { return Deno.env.get(name) || ""; }
function secretKey(): string {
  const direct = env("SUPABASE_SECRET_KEY") || env("SUPABASE_SERVICE_ROLE_KEY");
  if (direct) return direct;
  try { return String(JSON.parse(env("SUPABASE_SECRET_KEYS") || "{}").default || ""); }
  catch { return ""; }
}
function hex(bytes: Uint8Array): string {
  return [...bytes].map((b) => b.toString(16).padStart(2, "0")).join("");
}
async function sha256(value: string): Promise<string> {
  return hex(new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(value))));
}
async function hmacSha256(secret: string, message: string): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw", new TextEncoder().encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"],
  );
  return hex(new Uint8Array(await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(message))));
}
function safeEqual(a: string, b: string): boolean {
  if (!/^[a-f0-9]{64}$/i.test(a) || !/^[a-f0-9]{64}$/i.test(b)) return false;
  let diff = 0;
  for (let i = 0; i < 64; i++) diff |= a.toLowerCase().charCodeAt(i) ^ b.toLowerCase().charCodeAt(i);
  return diff === 0;
}
function callbackMessage(message: string, status = 400): Response {
  return new Response(
    `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Velora Shopify connection</title></head><body style="font:16px system-ui;max-width:640px;margin:12vh auto;padding:24px;color:#152235"><h1>Shopify connection not completed</h1><p>${message}</p><p>You can close this window and retry from Velora Commerce Integrations.</p></body></html>`,
    { status, headers: { "Content-Type": "text/html; charset=utf-8", "Cache-Control": "no-store", "Referrer-Policy": "no-referrer" } },
  );
}

Deno.serve(async (req: Request) => {
  if (req.method !== "GET") return new Response("GET required.", { status: 405 });
  const supabaseUrl = env("SUPABASE_URL").replace(/\/$/, "");
  const serviceKey = secretKey();
  const clientId = env("SHOPIFY_CLIENT_ID");
  const clientSecret = env("SHOPIFY_CLIENT_SECRET");
  if (!supabaseUrl || !serviceKey || !clientId || !clientSecret) {
    return callbackMessage("The server-side Shopify app configuration is incomplete. No merchant connection was created.", 503);
  }

  const url = new URL(req.url);
  const params = url.searchParams;
  const shop = (params.get("shop") || "").toLowerCase();
  const state = params.get("state") || "";
  const code = params.get("code") || "";
  const suppliedHmac = params.get("hmac") || "";
  const timestamp = Number(params.get("timestamp") || "0");
  const nowSeconds = Math.floor(Date.now() / 1000);

  if (!isValidShopifyCallbackFields(params)) {
    return callbackMessage("The provider callback is missing required authorization fields.");
  }
  if (Math.abs(nowSeconds - timestamp) > 600) {
    return callbackMessage("The provider callback timestamp has expired. Restart authorization.");
  }

  const canonical = [...params.entries()]
    .filter(([key]) => key !== "hmac" && key !== "signature")
    .sort(([aKey, aValue], [bKey, bValue]) => aKey.localeCompare(bKey) || aValue.localeCompare(bValue))
    .map(([key, value]) => `${key}=${value}`)
    .join("&");
  const expectedHmac = await hmacSha256(clientSecret, canonical);
  if (!safeEqual(suppliedHmac, expectedHmac)) {
    return callbackMessage("Shopify callback signature validation failed. No credentials were stored.", 401);
  }

  const redirectUri = supabaseUrl + CALLBACK_PATH;
  const admin = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });
  const stateHash = await sha256(state);
  const consumedAt = new Date().toISOString();
  const { data: oauthState, error: stateError } = await admin.schema("private")
    .from("commerce_oauth_states")
    .update({ consumed_at: consumedAt })
    .eq("state_hash", stateHash)
    .eq("provider", "shopify")
    .eq("shop_domain", shop)
    .eq("redirect_uri", redirectUri)
    .is("consumed_at", null)
    .gt("expires_at", consumedAt)
    .select("id, organization_id, user_id, requested_scopes, expires_at")
    .maybeSingle();

  if (stateError || !oauthState) {
    return callbackMessage("This authorization request is invalid, expired, or already used. Restart the connection from Velora.", 409);
  }

  if (isShopifyAuthorizationDenied(params)) {\n    return callbackMessage("Shopify authorization was declined. No merchant credentials were requested or stored.", 403);\n  }\n  if (!code) return callbackMessage("Shopify did not return an authorization code.", 400);\n\n  let tokenData: any;
  try {
    const tokenResponse = await fetch(`https://${shop}/admin/oauth/access_token`, {
      method: "POST",
      headers: { "Content-Type": "application/json", "Accept": "application/json" },
      body: JSON.stringify({ client_id: clientId, client_secret: clientSecret, code }),
      signal: AbortSignal.timeout(15000),
    });
    if (!tokenResponse.ok) {
      return callbackMessage("Shopify did not complete the token exchange. Restart authorization; no token was stored.", 502);
    }
    tokenData = await tokenResponse.json();
  } catch {
    return callbackMessage("Shopify token exchange failed or returned an unreadable response. Restart authorization.", 502);
  }
  const accessToken = String(tokenData?.access_token || "");
  const grantedScopes = String(tokenData?.scope || "").split(",").map((s: string) => s.trim()).filter(Boolean);
  const requestedScopes = Array.isArray(oauthState.requested_scopes) ? oauthState.requested_scopes : [];
  if (!accessToken || !requestedScopes.every((scope: string) => grantedScopes.includes(scope)) ||
      grantedScopes.some((scope: string) => !requestedScopes.includes(scope))) {
    return callbackMessage("Shopify did not grant exactly the requested read-only scopes. No connection was activated.", 403);
  }

  const accessExpiresAt = Number.isFinite(Number(tokenData?.expires_in))
    ? new Date(Date.now() + Number(tokenData.expires_in) * 1000).toISOString() : null;
  const refreshExpiresAt = Number.isFinite(Number(tokenData?.refresh_token_expires_in))
    ? new Date(Date.now() + Number(tokenData.refresh_token_expires_in) * 1000).toISOString() : null;
  const tokenSecret = JSON.stringify({
    provider: "shopify",
    token_type: "offline",
    access_token: accessToken,
    refresh_token: String(tokenData?.refresh_token || ""),
    access_expires_at: accessExpiresAt,
    refresh_expires_at: refreshExpiresAt,
    granted_scopes: grantedScopes,
    saved_at: new Date().toISOString(),
  });

  const { data: connectionId, error: finalizeError } = await admin.rpc("velora_finalize_shopify_oauth", {
    p_state_id: oauthState.id,
    p_shop_domain: shop,
    p_granted_scopes: grantedScopes,
    p_token_secret: tokenSecret,
    p_access_expires_at: accessExpiresAt,
    p_refresh_expires_at: refreshExpiresAt,
  });
  if (finalizeError || !connectionId) {
    return callbackMessage("The secure connection record could not be finalized. Restart authorization; no success was recorded.", 500);
  }

  const result = new URL(APP_RETURN_URL);
  result.searchParams.set("commerce_connection", "shopify_success");
  result.searchParams.set("shop", shop);
  return Response.redirect(result.toString(), 303);
});
