# Business summary: FusionBooks

A short, plain summary of what this app is for the business. Keep it current: any change that adds, removes or changes a feature, plan, price or payment updates this file in the same PR (Kyle's rule, 20 Dec 2026, HQ 6293).

Last checked: 20 Dec 2026 (HQ 6298), against `main` at `2f9996e`.

## What it is

- FusionBooks is Digital Fusion Studios' copy of Freshbos, Wes Bos's open-source (MIT) invoicing and accounting app. Repo `iamcanadian1973/freshbos`, upstream `wesbos/freshbos`. Source: [README](../README.md), [LICENSE](../LICENSE), HQ project 52.
- The name shown in the app is FusionBooks since 19 Dec 2026. It is set in one place, `APP_NAME` in `src/shared/app-info.ts`. Internal names (Worker, bucket, package, database class) still say freshbos. Source: PR #2, HQ 6125.
- It runs on Kyle's own Cloudflare account: one Worker (`freshbos-billing`), a SQLite Durable Object for the data and its own R2 bucket for files. Address: `billing.digitalfusionstudios.com`. Source: [deploy-billing.md](deploy-billing.md), HQ 5822.

## Who uses it

- Digital Fusion Studios, for its own billing. HQ project 52 calls it "our fork of Wes Bos's Freshbos app, used for DFS billing. Client: internal". Source: HQ project 52.
- Inside the app: the owner, plus team members with roles and two-factor sign-in. Source: [README](../README.md#features).
- DFS clients see their invoices and estimates through the client portal (view, accept, comment, pay). Source: [README](../README.md#features).
- Selling or offering FusionBooks to anyone outside DFS: Not decided yet.

## Plans and prices

- There are no plans or prices. FusionBooks is an internal tool and is not sold. Source: HQ project 52 ("Client: internal"); the repo has no pricing.
- Running cost: built to fit Cloudflare's free tier; R2 needs a card on file but uploads stay in the free 10 GB for most businesses. Source: [README](../README.md#install), [deploy-cloudflare.md](deploy-cloudflare.md).
- Whether it will ever have paid plans: Not decided yet.

## How money comes in

- FusionBooks itself brings in no money. It is how DFS bills its own clients. Source: HQ project 52.
- Client payments can be recorded by hand, or paid online through Stripe ("Pay now" on the client portal, saved cards for recurring invoices). Source: [README](../README.md#features), [configuration.md](configuration.md#stripe).
- On our deployment, the Stripe secrets are not set as Worker secrets, and email sending is off until Kyle decides. Source: [deploy-billing.md](deploy-billing.md#secrets-names-only).
- Whether DFS will take online card payments through Stripe: Not decided yet.

## Main features (built today)

All come from upstream Freshbos. Source: [README](../README.md#features) and the linked docs.

- Invoices and estimates: taxes, discounts, deposits, partial payments, attachments, client portal.
- Recurring invoices, issued and emailed on schedule ([recurring-invoices.md](recurring-invoices.md)).
- Reminders, late fees, payment receipts and owner notifications.
- Payments by hand or through Stripe, with refunds.
- Expenses: receipt scanning, emailed-in receipts, AI categorization, recurring expenses ([receipts.md](receipts.md), [ai-categorization.md](ai-categorization.md), [recurring-expenses.md](recurring-expenses.md)).
- Time tracking, projects and retainers.
- Reports, accounting and bank reconciliation, with bank feeds through Plaid or SimpleFIN.
- Documents in 16 languages, per client.
- Team accounts with roles and two-factor sign-in.
- MCP server for Claude and other AI assistants ([mcp.md](mcp.md)).
- Import from FreshBooks ([importing-from-freshbooks.md](importing-from-freshbooks.md)).
- Backups and restore points (Settings, Backups) ([updating.md](updating.md)).

DFS changes on top of upstream: the FusionBooks name (PR #2) and the DFS deployment record (PR #1).

Built but not switched on in our deployment: email, Stripe, bank feeds (Plaid) and admin import/backup routes have no Worker secrets set. Source: [deploy-billing.md](deploy-billing.md#secrets-names-only).

## Not built yet (planned or later)

Planned, all developer tools, not features (HQ project 52, Kyle's yes on 18 Dec 2026, HQ 5965):

- Catch our copy up with Wes Bos's latest `main` (HQ 5970).
- Sentry error reporting in development (HQ 5971).
- A name check for the Sentry error scrub (HQ 5972).
- A live Sentry check, waiting on Kyle's Sentry sign-up (HQ 5976).

Product features beyond upstream Freshbos: Not decided yet. No feature plan or design folder exists in this repo.
