import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import { buildSentMailboxQuery, findSentMessageForReview } from "../_shared/outbound-email-reconciliation.ts";

const env = (key: string) => Deno.env.get(key) || "";
const ALLOWED_ORIGINS = new Set([
  "https://velora-intelligence-site.vercel.app",
  "https://odorhenry002.github.io"
]);
function response(req: Request, status: number, body: Record<string, unknown>) {
  const origin = req.headers.get("Origin") || "";
  const headers = new Headers({ "Content-Type": "application/json", "Vary": "Origin" });
  if (ALLOWED_ORIGINS.has(origin)) {
    headers.set("Access-Control-Allow-Origin", origin);
    headers.set("Access-Control-Allow-Headers", "authorization, apikey, content-type, x-client-info");
    headers.set("Access-Control-Allow-Methods", "POST, OPTIONS");
  }
  return new Response(status === 204 ? null : JSON.stringify(body), { status, headers });
}
function decode64(value: string): Uint8Array {
  return Uint8Array.from(atob(value), (char) => char.charCodeAt(0));
}
function encodeBase64Url(value: string): string {
  return value.replace(/-/g, "+").replace(/_/g, "/") + "=".repeat((4 - value.length % 4) % 4);
}
async function gmailAccessToken(db: any, organizationId: string, ownerId: string) {
  const clientId = env("GOOGLE_CLIENT_ID");
  const clientSecret = env("GOOGLE_CLIENT_SECRET");
  const encryptionKey = env("GMAIL_TOKEN_ENCRYPTION_KEY");
  if (!clientId || !clientSecret || !encryptionKey) throw new Error("Google OAuth server configuration is incomplete.");
  const { data: connection, error } = await db.from("velora_gmail_connections")
    .select("id,user_id,email,scopes,connection_status,refresh_token_ciphertext,refresh_token_iv")
    .eq("organization_id", organizationId).eq("user_id", ownerId)
    .eq("email", "odorhenry56@gmail.com").eq("connection_status", "connected").maybeSingle();
  if (error || !connection) throw new Error("The authorised Gmail connection is unavailable.");
  if (!Array.isArray(connection.scopes) || !connection.scopes.includes("https://www.googleapis.com/auth/gmail.readonly"))
    throw new Error("The connected Gmail account does not have the required read-only scope.");
  const keyBytes = decode64(encryptionKey);
  if (keyBytes.length !== 32) throw new Error("Gmail encryption key is invalid.");
  const key = await crypto.subtle.importKey("raw", keyBytes, { name: "AES-GCM" }, false, ["decrypt"]);
  const clear = await crypto.subtle.decrypt(
    { name: "AES-GCM", iv: decode64(connection.refresh_token_iv) },
    key,
    decode64(connection.refresh_token_ciphertext)
  );
  const refreshToken = new TextDecoder().decode(clear);
  const tokenResponse = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      client_id: clientId, client_secret: clientSecret,
      refresh_token: refreshToken, grant_type: "refresh_token"
    }),
    signal: AbortSignal.timeout(15000)
  });
  const tokenData = await tokenResponse.json();
  if (!tokenResponse.ok || !tokenData.access_token) throw new Error("Google access-token refresh failed.");
  return String(tokenData.access_token);
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return response(req, 204, {});
  if (req.method !== "POST") return response(req, 405, { error: "POST required" });
  const origin = req.headers.get("Origin") || "";
  if (origin && !ALLOWED_ORIGINS.has(origin)) return response(req, 403, { error: "Origin not allowed" });

  const url = env("SUPABASE_URL");
  const anonKey = env("SUPABASE_ANON_KEY");
  const serviceKey = env("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !anonKey || !serviceKey) return response(req, 503, { error: "Backend configuration unavailable" });
  const bearer = (req.headers.get("Authorization") || "").replace(/^Bearer\\s+/i, "");
  if (!bearer) return response(req, 401, { error: "Sign-in required" });
  const userClient = createClient(url, anonKey, { global: { headers: { Authorization: `Bearer ${bearer}` } } });
  const { data: authData, error: authError } = await userClient.auth.getUser(bearer);
  if (authError || !authData.user) return response(req, 401, { error: "Invalid session" });

  let body: any;
  try { body = await req.json(); } catch { return response(req, 400, { error: "Valid JSON required" }); }
  if (!body || typeof body.action_id !== "string" || !/^[0-9a-f-]{36}$/i.test(body.action_id))
    return response(req, 400, { error: "Valid action_id required" });

  const db = createClient(url, serviceKey, { auth: { persistSession: false } });
  const { data: action, error: actionError } = await db.from("velora_action_requests")
    .select("id,organization_id,action_type,status,recipient,subject,created_at,updated_at")
    .eq("id", body.action_id).maybeSingle();
  if (actionError || !action) return response(req, 404, { error: "Action not found" });
  const { data: organization, error: organizationError } = await db.from("organizations")
    .select("id,owner_id").eq("id", action.organization_id).maybeSingle();
  if (organizationError || !organization || organization.owner_id !== authData.user.id)
    return response(req, 403, { error: "Workspace owner approval required" });
  if (action.action_type !== "email" || action.status !== "send_uncertain")
    return response(req, 409, { error: "Only send_uncertain email actions can be reviewed." });

  const recipient = String(action.recipient || "").trim();
  const subject = String(action.subject || "").replace(/[\\r\\n]/g, " ").replace(/\\s+/g, " ").trim();
  const createdAt = Date.parse(action.created_at || "");
  const updatedAt = Date.parse(action.updated_at || "");
  if (!recipient || !subject || !Number.isFinite(createdAt) || !Number.isFinite(updatedAt) || updatedAt < createdAt)
    return response(req, 422, { error: "The action lacks valid recipient, subject, or timestamps." });
  // updated_at is the timestamp when the action entered its uncertain state.
  // Search a bounded window ending near that event, even for older action rows.
  const notBeforeMs = Math.max(0, createdAt - 5 * 60 * 1000, updatedAt - 24 * 60 * 60 * 1000);
  const notAfterMs = updatedAt + 5 * 60 * 1000;
  if (notAfterMs < notBeforeMs) return response(req, 422, { error: "The action time window is invalid." });

  let accessToken: string;
  try { accessToken = await gmailAccessToken(db, action.organization_id, authData.user.id); }
  catch (error) { return response(req, 503, { error: (error as Error).message }); }

  let query: string;
  try { query = buildSentMailboxQuery({ recipient, notBeforeMs, notAfterMs }); }
  catch { return response(req, 422, { error: "Could not build a safe bounded Sent search." }); }
  const listResponse = await fetch(
    "https://gmail.googleapis.com/gmail/v1/users/me/messages?q=" + encodeURIComponent(query) + "&maxResults=20",
    { headers: { Authorization: "Bearer " + accessToken }, signal: AbortSignal.timeout(15000) }
  );
  if (!listResponse.ok) return response(req, 502, { error: "Gmail Sent search failed; no action state was changed." });
  const listing = await listResponse.json();
  const refs = (listing.messages || []).filter((item: any) => item?.id).slice(0, 20);
  if (listing.nextPageToken) return response(req, 200, {
    ok: true, action_id: action.id, mailbox: "odorhenry56@gmail.com",
    outcome: "search_incomplete", candidate_message_ids: [], review_required: true,
    action_status_unchanged: true,
    note: "Gmail returned more results than the bounded first page. No no-match conclusion is safe; narrow the review or inspect the mailbox manually."
  });
  const messages: any[] = [];
  for (const ref of refs) {
    const detail = await fetch(
      "https://gmail.googleapis.com/gmail/v1/users/me/messages/" + encodeURIComponent(ref.id) +
      "?format=metadata&metadataHeaders=To&metadataHeaders=Subject",
      { headers: { Authorization: "Bearer " + accessToken }, signal: AbortSignal.timeout(12000) }
    );
    if (detail.ok) messages.push(await detail.json());
  }
  const match = findSentMessageForReview({ recipient, subject, notBeforeMs, notAfterMs, messages });
  return response(req, 200, {
    ok: true,
    action_id: action.id,
    mailbox: "odorhenry56@gmail.com",
    outcome: match.status,
    candidate_message_ids: match.candidateIds,
    candidate_thread_id: match.status === "review_candidate" ? match.threadId : null,
    candidate_message_id: match.status === "review_candidate" ? match.messageId : null,
    review_required: match.status === "review_candidate" || match.status === "ambiguous",
    action_status_unchanged: true,
    sent_mailbox_search_only: true,
    note: "A Sent match is provider-side evidence only. This endpoint does not mark the action executed, confirm delivery, update applications, write audit records, or retry/send email."
  });
});
