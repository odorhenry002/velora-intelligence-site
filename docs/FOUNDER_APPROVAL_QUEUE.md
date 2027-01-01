# Founder Approval Queue

## Purpose

The founder approval queue is the human decision point between internal opportunity research and external commercial action. It is designed to show the founder exactly which real RFQs, proposals, outreach messages, bids, purchase orders, payment releases, fulfilment decisions and contract drafts need review.

## Workflow

1. An internal worker or authorized workspace member prepares a real document or decision request.
2. The request is saved as awaiting_review with source/evidence, counterparty, sector, amount, due date and draft text or secure document URL.
3. The owner/admin reviews the record and can approve, request changes or reject it.
4. If a signature is required, approval moves it to ready_for_signature.
5. After the parties execute the agreement using their agreed signing method, the owner/admin records the HTTPS URL of the fully executed copy. The database requires a signed document URL, signer and timestamp before a signature-required record can be marked signed or completed.
6. The item can then be marked completed when the associated action is actually complete.

## Security

- All records are scoped to an organization.
- Only organization owners and admins can select, insert or update records.
- The creator must be the signed-in user.
- Anonymous access is revoked and no delete policy exists.
- Source, draft and executed-document URLs must use HTTPS.
- RLS is enabled; the owner/admin policies use the existing private.is_org_member helper.

## Important limitations

- The queue does not send emails, submit bids, accept offers, execute contracts or collect money.
- It is not a digital-signature provider. It tracks the decision and the URL of the executed copy after signing through an agreed external/manual process.
- No synthetic contract, buyer acceptance or signature was created. The queue is empty until a genuine commercial document needs the founder's decision.
- No action should be marked signed without the fully executed document. No transaction should be marked won or revenue until funds and fulfilment evidence exist.
