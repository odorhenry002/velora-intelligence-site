// Capture PostgREST error results and rejected writes so compensation cannot
// replace the original importer failure.
export async function captureRunLedgerFailure(
  writeFailure: () => PromiseLike<{ error: unknown }>,
): Promise<string | null> {
  try {
    const { error } = await writeFailure();
    if (!error) return null;
    return error instanceof Error
      ? error.message.slice(0, 500)
      : String((error as { message?: unknown }).message ?? "Unable to persist TED run failure status.").slice(0, 500);
  } catch (error) {
    return error instanceof Error
      ? error.message.slice(0, 500)
      : "Run-ledger failure update rejected unexpectedly.";
  }
}
