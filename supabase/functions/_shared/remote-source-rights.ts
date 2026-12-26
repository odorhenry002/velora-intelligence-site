export type RemoteSourceRegistryEntry = {
  source_name: string;
  source_url: string;
  enabled: boolean;
  health_status: string;
  rights_status: string;
};

const APPROVED_REMOTE_FEEDS = new Map<string, string>([
  ["Jobicy", "https://jobicy.com/api/jobs?count=50"],
  ["Himalayas", "https://himalayas.app/jobs/api?limit=20"]
]);

/** Return only the exact feeds whose current registry state permits public open-data ingestion. */
export function selectApprovedRemoteFeeds(rows: unknown): RemoteSourceRegistryEntry[] {
  if (!Array.isArray(rows)) return [];
  return rows.filter((value): value is RemoteSourceRegistryEntry => {
    if (!value || typeof value !== "object") return false;
    const row = value as Record<string, unknown>;
    const expectedUrl = APPROVED_REMOTE_FEEDS.get(String(row.source_name || ""));
    return Boolean(expectedUrl) &&
      row.source_url === expectedUrl &&
      row.enabled === true &&
      row.health_status === "healthy" &&
      row.rights_status === "open_data";
  });
}
