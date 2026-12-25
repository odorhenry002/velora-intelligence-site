/** Fail-closed email automation switch. Only the exact string "false" releases the pause. */
export function isEmailAutomationPaused(value: string | null | undefined): boolean {
  return value !== "false";
}
