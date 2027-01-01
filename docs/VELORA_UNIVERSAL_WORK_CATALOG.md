# Velora Universal Work & Business Task Catalogue

**Status:** Task-worker coverage expanded and deployed as `velora-task-worker` version 17 on 17 December 2026.

Velora is designed to support work across personal employment, freelance, consulting, business operations, procurement, commerce and all 17 sector engines. Cybersecurity is one service category, not the platform's primary or exclusive purpose.

## Work categories

- **Software and technology:** software engineering, website development, mobile apps, API integration, database engineering, QA/testing, technical support, automation, cloud architecture, DevOps/SRE and authorized defensive cybersecurity.
- **Creative and communications:** writing, editing, research synthesis, translation/localization, graphic design, video/audio production, marketing content and social-media planning.
- **Data and administration:** data entry, data cleaning, analysis, visualization, virtual assistance, documentation, reporting and workflow administration.
- **Customer and commercial work:** customer support, customer success, sales enablement, lead research, business development drafts, product management and e-commerce operations.
- **People and learning:** recruitment/HR support, education, tutoring, curriculum design and training materials.
- **Finance and business operations:** bookkeeping organization, business operations, process design, project management and management reporting.
- **Built environment and industry:** architecture/engineering support, construction estimation, manufacturing sourcing, agriculture operations, energy project screening and industrial procurement.
- **Trade and logistics:** procurement operations, supplier research, RFQ preparation, price comparison, logistics operations, supply-chain planning, maritime sourcing, aviation analysis and real-estate analysis.
- **Funding and public-sector workflows:** grant screening, investment screening, tender/bid screening, compliance checklists and proposal/application drafts.
- **General professional work:** a general-purpose task category for work that does not fit a named category, provided the task is lawful and sufficiently specified.

## Two-sided marketplace

Velora must support both:
1. **People seeking paid work:** employment, remote roles, freelance projects, consulting, retainers, contract work, paid research and digital services.
2. **Organizations buying work:** project briefs, service requests, RFQs, proposals, supplier work, delivery milestones and customer acceptance.

Keep personal employment opportunities distinct from corporate contracts, tenders, grants, procurement opportunities and supplier deals. Reuse common discovery, evidence, matching, proposal, workflow, delivery and revenue infrastructure without conflating their eligibility or legal requirements.

## What the current worker does

The deployed task worker accepts a wider set of task types, creates structured internal drafts, and runs a separate AI quality review before accepting an output. It can prepare code, plans, reports, research syntheses, proposals, documents, scripts, analysis and operational materials from supplied inputs.

The worker does **not** independently browse the public internet, log into third-party platforms, send emails or messages, submit job or grant applications, publish listings, change production systems, place orders, sign contracts, move money or complete physical-world work. Those require separate source connectors or authenticated action adapters, explicit scopes and a bounded authorization mandate. A task draft is not proof that the real-world job has been completed.

## Autonomy and controls

Automate routine, reversible steps only when an authorized integration and pre-approved mandate exist. Apply least privilege, tenant isolation, idempotency, limits, validation, audit receipts, retry budgets and rollback/compensation paths. Escalate legal signatures, identity checks, regulated approvals, high-value or irreversible commitments, fraud/sanctions/safety alerts and actions outside the mandate.

Never invent user qualifications, work history, certifications, client results, evidence, prices or eligibility. Do not describe a service as completed until there is a recorded deliverable and acceptance evidence. Use licensed providers for regulated financial, insurance, healthcare, aviation and other restricted activities where required.

## Coverage is not a guarantee

A supported task type means the worker can attempt an internal deliverable when a task is queued and sufficient inputs are supplied. It does not mean every job listing is indexed, every skill is available, every task is automatically generated, every external platform is connected, or every task will succeed. Measure queue throughput, output quality, completion, customer acceptance and unit economics before making performance claims.


## Private task deliverables

When the Universal Workbench worker completes a task, it now attempts to save a Markdown copy of the generated draft in the private `velora-task-artifacts` Storage bucket. Artifact metadata is stored in `public.automation_job_artifacts`, with workspace-member read access enforced by RLS. The Workbench requests short-lived signed download URLs for authorized members. A failed artifact upload is reported separately and does not erase the task's generated draft. Current file limits are 1 MiB and Markdown/plain text only; this is a text-deliverable path, not a general binary document renderer.
