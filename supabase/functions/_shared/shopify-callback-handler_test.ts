import { handleShopifyCallback } from "./shopify-callback-handler.ts";
import { canonicalizeShopifyQuery, hmacSha256Hex } from "./shopify-oauth.ts";

const NOW = 1_800_000_000_000;
const STATE = "a".repeat(64);
const SECRET = "test-shopify-secret";

async function signedDenialUrl(): Promise<string> {
  const params = new URLSearchParams({
    error: "access_denied",
    error_description: "merchant declined",
    shop: "velora-demo.myshopify.com",
    state: STATE,
    timestamp: String(Math.floor(NOW / 1000)),
  });
  params.set("hmac", await hmacSha256Hex(SECRET, canonicalizeShopifyQuery(params)));
  return `https://project.supabase.co/functions/v1/commerce-connection-callback?${params.toString()}`;
}

function dependencies(calls: string[], fetchCalls: string[]) {
  return {
    env: (name: string) => ({
      SUPABASE_URL: "https://project.supabase.co",
      SUPABASE_SERVICE_ROLE_KEY: "test-service-role",
      SHOPIFY_CLIENT_ID: "test-client",
      SHOPIFY_CLIENT_SECRET: SECRET,
    } as Record<string, string>)[name] || "",
    createAdmin: (_url: string, _key: string) => ({
      rpc: async (name: string, _args: Record<string, unknown>) => {
        calls.push(name);
        if (name === "velora_consume_shopify_oauth_state") {
          return { data: [{ id: "state-id", requested_scopes: ["read_products", "read_inventory"] }], error: null };
        }
        return { data: "connection-id", error: null };
      },
    }),
    fetcher: async (...args: Parameters<typeof fetch>) => {
      fetchCalls.push(String(args[0]));
      throw new Error("Network fetch must not run in this test");
    },
    now: () => NOW,
  };
}

Deno.test("signed Shopify authorization denial consumes state and never exchanges or finalizes a token", async () => {
  const calls: string[] = [];
  const fetchCalls: string[] = [];
  const url = await signedDenialUrl();
  const response = await handleShopifyCallback(
    new Request(url, { method: "GET" }),
    dependencies(calls, fetchCalls),
  );

  if (response.status !== 403) throw new Error(`Expected 403 denial, got ${response.status}`);
  const html = await response.text();
  if (!html.includes("Shopify authorization was declined")) throw new Error("Expected neutral decline message");
  if (html.includes("merchant declined")) throw new Error("Provider error description leaked into response");
  if (calls.join(",") !== "velora_consume_shopify_oauth_state") {
    throw new Error(`Unexpected RPC sequence: ${calls.join(",")}`);
  }
  if (fetchCalls.length !== 0) throw new Error("Token exchange was attempted after denial");
});

Deno.test("invalid HMAC denial does not consume state or contact Shopify", async () => {
  const calls: string[] = [];
  const fetchCalls: string[] = [];
  const url = new URL(await signedDenialUrl());
  url.searchParams.set("hmac", "f".repeat(64));
  const response = await handleShopifyCallback(
    new Request(url.toString(), { method: "GET" }),
    dependencies(calls, fetchCalls),
  );

  if (response.status !== 401) throw new Error(`Expected 401 for invalid HMAC, got ${response.status}`);
  if (calls.length !== 0) throw new Error("Invalid HMAC reached state-consumption RPC");
  if (fetchCalls.length !== 0) throw new Error("Invalid HMAC contacted Shopify");
});
