/** Fail-closed email automation switch. Only the exact string "false" releases the pause. */
export function isEmailAutomationPaused(value) {
  return value !== "false";
}
