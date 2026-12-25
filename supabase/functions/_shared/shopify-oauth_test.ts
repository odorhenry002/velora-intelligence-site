import {
  canonicalizeShopifyQuery,
  isShopifyAuthorizationDenied,
  isValidShopifyCallbackFields,
  SHOP_RE,
} from "./shopify-oauth.ts";

Deno.test("accepts a valid Shopify shop domain", () => {
  if (!SHOP_RE.test("velora-demo.myshopify.com")) throw new Error("valid domain rejected");
});
Deno.test("rejects lookalike and non-Shopify domains", () => {
  for (const value of ["myshopify.com.evil.test", "velora-demo.shopify.com", "https://velora-demo.myshopify.com", "bad_domain.myshopify.com"]) {
    if (SHOP_RE.test(value)) throw new Error(`unsafe domain accepted: ${value}`);
  }
});
Deno.test("canonicalizes sorted parameters and excludes hmac/signature", () => {
  const params = new URLSearchParams("state=abc&shop=velora.myshopify.com&hmac=secret&timestamp=123&signature=legacy");
  const actual = canonicalizeShopifyQuery(params);
  if (actual !== "shop=velora.myshopify.com&state=abc&timestamp=123") throw new Error(actual);
});
Deno.test("identifies Shopify authorization denial", () => {
  const denied = new URLSearchParams("error=access_denied&error_description=merchant+declined");
  if (!isShopifyAuthorizationDenied(denied)) throw new Error("denial not detected");
  if (isShopifyAuthorizationDenied(new URLSearchParams("code=auth-code"))) throw new Error("success marked denied");
});
Deno.test("allows denial callbacks without a code but requires state/shop/timestamp", () => {
  const params = new URLSearchParams(`error=access_denied&shop=velora.myshopify.com&state=${"a".repeat(64)}&timestamp=1700000000`);
  if (!isValidShopifyCallbackFields(params)) throw new Error("valid denial rejected");
});
Deno.test("rejects callback missing code when not denied", () => {
  const params = new URLSearchParams(`shop=velora.myshopify.com&state=${"a".repeat(64)}&timestamp=1700000000`);
  if (isValidShopifyCallbackFields(params)) throw new Error("missing code accepted");
});
Deno.test("rejects malformed state and shop on denial callback", () => {
  const params = new URLSearchParams("error=access_denied&shop=evil.test&state=bad&timestamp=1700000000");
  if (isValidShopifyCallbackFields(params)) throw new Error("malformed denial accepted");
});
