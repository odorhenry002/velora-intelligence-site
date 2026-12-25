export type WorkspaceLookupResult<T> = { data: T | null; error: unknown | null };

export type WorkspaceAuthorizationLookups = {
  findOrganization: (organizationId: string) => Promise<WorkspaceLookupResult<{ id: string; owner_id: string }>>;
  findMembership: (organizationId: string, userId: string) => Promise<WorkspaceLookupResult<{ role: string }>>;
};

/**
 * Only a workspace owner or administrator may start a marketplace connection.
 * Lookups are deliberately scoped by BOTH organization and authenticated user.
 */
export async function canManageWorkspace(
  organizationId: string,
  userId: string,
  lookups: WorkspaceAuthorizationLookups,
): Promise<boolean> {
  const organizationResult = await lookups.findOrganization(organizationId);
  if (organizationResult.error || !organizationResult.data) return false;

  const membershipResult = await lookups.findMembership(organizationId, userId);
  if (membershipResult.error) return false;

  const role = String(membershipResult.data?.role || "").toLowerCase();
  return organizationResult.data.owner_id === userId || ["owner", "admin"].includes(role);
}
