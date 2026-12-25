import { canManageWorkspace, type WorkspaceAuthorizationLookups } from "./commerce-connection-start-auth.ts";

const USER_A = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa";
const USER_B = "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb";
const ORG_A = "11111111-1111-4111-8111-111111111111";
const ORG_B = "22222222-2222-4222-8222-222222222222";

function lookups(
  organizations: Record<string, { id: string; owner_id: string }>,
  memberships: Record<string, { role: string }>,
): WorkspaceAuthorizationLookups {
  return {
    findOrganization: async (organizationId) => ({
      data: organizations[organizationId] ?? null,
      error: null,
    }),
    findMembership: async (organizationId, userId) => ({
      data: memberships[`${organizationId}:${userId}`] ?? null,
      error: null,
    }),
  };
}

Deno.test("workspace A owner cannot start Shopify authorization for workspace B", async () => {
  const deps = lookups(
    {
      [ORG_A]: { id: ORG_A, owner_id: USER_A },
      [ORG_B]: { id: ORG_B, owner_id: USER_B },
    },
    {},
  );
  if (await canManageWorkspace(ORG_B, USER_A, deps)) {
    throw new Error("Cross-tenant owner was incorrectly authorized for workspace B");
  }
});

Deno.test("workspace A administrator cannot start Shopify authorization for workspace B", async () => {
  const deps = lookups(
    {
      [ORG_A]: { id: ORG_A, owner_id: USER_B },
      [ORG_B]: { id: ORG_B, owner_id: USER_B },
    },
    { [`${ORG_A}:${USER_A}`]: { role: "admin" } },
  );
  if (await canManageWorkspace(ORG_B, USER_A, deps)) {
    throw new Error("Workspace A admin membership was incorrectly accepted for workspace B");
  }
});

Deno.test("workspace owner and administrator remain authorized for their own workspace", async () => {
  const deps = lookups(
    { [ORG_A]: { id: ORG_A, owner_id: USER_A }, [ORG_B]: { id: ORG_B, owner_id: USER_B } },
    { [`${ORG_B}:${USER_A}`]: { role: "admin" } },
  );
  if (!await canManageWorkspace(ORG_A, USER_A, deps)) throw new Error("Workspace owner was denied");
  if (!await canManageWorkspace(ORG_B, USER_A, deps)) throw new Error("Workspace administrator was denied");
});

Deno.test("membership lookup errors fail closed", async () => {
  const deps: WorkspaceAuthorizationLookups = {
    findOrganization: async (organizationId) => ({
      data: { id: organizationId, owner_id: USER_B },
      error: null,
    }),
    findMembership: async () => ({ data: { role: "admin" }, error: new Error("lookup failed") }),
  };
  if (await canManageWorkspace(ORG_A, USER_A, deps)) {
    throw new Error("Authorization was granted when the membership lookup failed");
  }
});
