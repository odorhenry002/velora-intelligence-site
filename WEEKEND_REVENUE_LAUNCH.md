# Velora Weekend Revenue Launch Runbook

**Purpose:** Convert a real buyer enquiry into a scoped, paid and properly delivered service. This is an operating checklist, not a revenue forecast or guarantee.

## Offers currently published in the Velora Store

| Offer | Current price | What must be agreed before checkout |
|---|---:|---|
| Business Research Report | ₦25,000 | The business question, geography, research depth, source expectations and report format |
| Supplier Research Package | ₦50,000 | First paid pilot: one category or live tender, up to five supplier/partner candidates across up to two countries, evidence-linked comparison, risk/gap checklist and next-step brief. Scope and delivery date confirmed before payment |
| Procurement Support Package | ₦75,000 | RFQ scope, buyer specification, quote-comparison inputs, required documents and decision deadline |

Do not promise a delivery date or scope until capacity and requirements have been checked. Do not describe a supplier as verified unless verification checks have actually been completed. These packages do not include contacting suppliers, submitting tenders, placing orders, signing contracts or making payments on a customer's behalf.

## Enquiry-to-cash workflow

1. **Receive a qualified enquiry.** Capture the buyer's organization, country, problem, required output, deadline, budget range and source links.
2. **Check feasibility.** Confirm that the work can be completed with available data and capacity. Identify any missing client inputs.
3. **Agree scope in writing.** State deliverables, exclusions, price, currency, delivery date, revision policy and customer responsibilities.
4. **Create the order.** Direct the customer to the matching published package in the Velora Store and ask them to sign in before checkout.
5. **Verify payment.** Treat the order as paid only when the server-side Paystack verifier or signed webhook confirms the matching reference, amount and currency.
6. **Check the delivery queue.** A verified payment creates a fulfilment record automatically. Open the owner-only Revenue & Delivery Control page to assign the delivery type, due date and summary.
7. **Deliver and record evidence.** Send the agreed deliverable through the agreed channel, record the handover reference and mark delivered. Mark accepted only after customer acceptance.
8. **Reconcile.** Review the paid order and revenue ledger. Pending orders, proposals and pipeline value are not cash received.

## Short WhatsApp introduction

Hello. I’m reaching out from Velora Intelligence. We support businesses with focused market research, supplier discovery and procurement documentation. If your team has a current sourcing or research requirement, I can first review the brief and confirm whether we can deliver a clearly scoped package. No obligation—would this be relevant to a current need?

## Short follow-up after a buyer responds

Thank you. Please share the product or business question, target country/region, required output, deadline and any public reference links. I’ll review feasibility and confirm the scope, price and delivery date in writing before you proceed.

## Customer intake checklist

- Buyer name and organization
- Country and preferred contact method
- Research question or product specification
- Target geography and quantity, if relevant
- Required deliverable and file format
- Deadline and time zone
- Public source links and client-provided inputs
- Budget range, if the buyer wishes to share it
- Any confidentiality or data-handling requirements

## Owner operations

- Public Store: store.html
- Owner order and delivery control: store-revenue-delivery-control.html
- Payment and reconciliation instructions: PAYMENTS_SETUP.md
- Published service catalogue: Business_Services_Catalogue.md

## Current constraints

The latest database audit found seven pending orders totalling ₦175,000, zero paid orders, zero store receipt entries and zero fulfilment records at the time of the audit. Recheck the live ledger before quoting these numbers to a customer or investor. The new payment-to-fulfilment queue is deployed, but no successful customer payment has yet been evidenced. A successful payment is still required before revenue can be claimed.

The three digital toolkits remain unpublished pending owner approval of their public listings and prices. The ten product files are already provisioned in the private `velora-digital-products` bucket, and the `store-digital-delivery` function issues 10-minute signed download links only for verified paid digital orders. The Store page was updated to stop linking customers directly to the public GitHub source folder; the update is awaiting GitHub Pages deployment. Do not send mass unsolicited messages, invent client demand, claim guaranteed outcomes or make commitments on behalf of a customer.
