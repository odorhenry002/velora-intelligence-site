export const SHOP_RE = /^[a-z0-9][a-z0-9-]*\\.myshopify\\.com$/;

export function canonicalizeShopifyQuery(params: URLSearchParams): string {
  return [...params.entries()]
    .filter(([key]) => key !== "hmac" && key !== "signature")
    .sort(([ak, av], [bk, bv]) => ak.localeCompare(bk) || av.localeCompare(bv))
    .map(([key, value]) => `${key}=${value}`)
    .join("&");
}

export function isShopifyAuthorizationDenied(params: URLSearchParams): boolean {
  return params.get("error") === "access_denied";
}

export function isValidShopifyCallbackFields(params: URLSearchParams): boolean {
  const shop = (params.get("shop") || "").toLowerCase();
  const state = params.get("state") || "";
  const timestamp = Number(params.get("timestamp") || "0");
  return SHOP_RE.test(shop) && /^[a-f0-9]{64}$/i.test(state) &&
    Number.isSafeInteger(timestamp) && timestamp > 0 &&
    (isShopifyAuthorizationDenied(params) || Boolean(params.get("code")));
}
