# Milestone 5 — truthful opportunity preparation

## Objective
Verify one opportunity-preparation cycle from source evidence and a private PDF CV through bounded AI generation, required-section validation, tenant-scoped draft persistence, and a review-ready status. Preparation is draft-only; no portal submission, external message, or commercial commitment is part of this milestone.

## Implemented in this branch
- Shared scheduled-worker provider client for Groq primary and Gemini fallback.
- Gemini fallback remains disabled unless `VELORA_ALLOW_GEMINI_CV_FALLBACK=true`.
- Bounded provider timeout, retry count, retry delay, and output-token ceiling (default 2,800; hard cap 4,200).
- Retryable HTTP/network failures are returned as stable categories so the queue's capped retry policy can classify them without persisting raw provider response bodies.
- Authentication failures are not retried.
- Provider usage, latency, attempt count, and fallback selection are recorded in the existing capacity-event metadata.
- Deterministic tests cover success, retry, auth failure, opt-in fallback, and token caps.

## Required end-to-end evidence before throughput increases
1. One source listing has a verifiable original URL, source provenance, and a fresh `verified_open` status. Eligibility restrictions are reported as requirements to verify, not used to filter the listing.
2. A private PDF CV is owner-scoped, selectable text is extracted, and OCR/manual review is required for image-only PDFs.
3. Provider authentication is verified using configured server-side secrets without exposing them. Groq succeeds, or an explicitly enabled Gemini fallback succeeds.
4. The generated package contains all required sections and candidate claims are supported by the supplied CV. Unknown facts are marked for the user's input.
5. Draft fields persist to the correct application record and the preparation queue reaches `ready` only after the save succeeds.
6. Provider usage/latency/fallback and failures are auditable. A failed draft must not be represented as prepared.
7. Human review remains required. No application is submitted and no email is sent.

## Production safety
- Do not enable `auto_prepare_enabled`, `auto_submit_enabled`, or `auto_email_enabled` as part of this code change.
- Do not remove the scheduled worker's pause or source-verification guards.
- Do not deploy this branch to production until CI, fixture tests, provider-auth verification, and a controlled one-record end-to-end test all pass.
- Existing queued/ready rows are not proof of completed preparation.
