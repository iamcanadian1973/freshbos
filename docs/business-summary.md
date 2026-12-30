# Business summary: FusionBooks

A short, plain summary of what this app is for the business. Keep it current: any change that adds, removes or changes a feature, plan, price or payment updates this file in the same PR (Kyle's rule, 20 Dec 2026, HQ 6293).

Last checked: 29 Dec 2026 (HQ 8582), against the upstream catch-up: upstream `github.com/wesbos/freshbos` release v0.8.25 (`2e15129`) merged into ours.

## What the app is

- FusionBooks is Digital Fusion Studios' copy of Freshbos, an open-source (MIT) invoicing and accounting app. Repo `iamcanadian1973/freshbos`, upstream `github.com/wesbos/freshbos`. Source: [README](../README.md), [LICENSE](../LICENSE), HQ project 52.
- The name shown in the app is FusionBooks since 19 Dec 2026. It is set in one place, `APP_NAME` in `src/shared/app-info.ts`; `src/shared/brand-name.test.ts` fails if a message people see says Freshbos again (HQ 6366). Internal names (Worker, bucket, package, database class) still say freshbos. Source: PR #2, HQ 6125.
- It runs on Kyle's own Cloudflare account: one Worker (`freshbos-billing`), SQLite Durable Objects for the books and for sign-in, and its own R2 bucket for files. Address: `billing.digitalfusionstudios.com`; we use one address. Source: [deploy-billing.md](deploy-billing.md), HQ 5822.

## Who uses it

- Digital Fusion Studios, for its own billing. HQ project 52 calls it "our fork of [the original author's] Freshbos app, used for DFS billing. Client: internal". Source: HQ project 52.
- Inside the app: the owner, plus team members with roles and two-factor sign-in. Source: [README](../README.md#features).
- DFS clients see their invoices and estimates through the client portal (view, accept, comment, pay). Source: [README](../README.md#features).
- Selling or offering FusionBooks to anyone outside DFS: Not decided yet.

## Plans and prices

- There are no plans or prices. FusionBooks is an internal tool and is not sold. Source: HQ project 52 ("Client: internal"); the repo has no pricing.
- Running cost: built to fit Cloudflare's free tier; R2 needs a card on file but uploads stay in the free 10 GB for most businesses. Source: [README](../README.md#install), [deploy-cloudflare.md](deploy-cloudflare.md).
- Whether it will ever have paid plans: Not decided yet.

## How money comes in

- FusionBooks itself brings in no money. It is how DFS bills its own clients. Source: HQ project 52.
- Client payments can be recorded by hand (check, cash, credit card, bank transfer, PayPal, ACH, TelPay or other), or paid online through Stripe ("Pay now" on the client portal, saved cards, AutoPay, Charge card) or PayPal. Source: [README](../README.md#features), [configuration.md](configuration.md#stripe), [configuration.md](configuration.md#paypal).
- On our deployment, the Stripe secrets are not set as Worker secrets, PayPal is not set up in Settings, and email sending is off until Kyle decides. Source: [deploy-billing.md](deploy-billing.md#secrets-names-only).
- Whether DFS will take online payments through Stripe or PayPal: Not decided yet.

## Main features

All built today, and all from upstream Freshbos. Source: [README](../README.md#features) and the linked docs.

- Invoices and estimates: taxes, discounts, deposits, partial payments, attachments, client portal.
- Agreements clients e-sign, with templates, several signers and a signed PDF ([agreements.md](agreements.md)).
- Recurring invoices, issued on schedule as drafts, or emailed when chosen ([recurring-invoices.md](recurring-invoices.md)).
- Reminders, late fees, payment receipts and owner notifications.
- Payments by hand or through Stripe or PayPal, with refunds, AutoPay and Charge card.
- Expenses: receipt scanning, emailed-in receipts, AI categorization, recurring expenses ([receipts.md](receipts.md), [ai-categorization.md](ai-categorization.md), [recurring-expenses.md](recurring-expenses.md)).
- Time tracking, projects and retainers.
- Reports, accounting and bank reconciliation, with bank feeds through Plaid or SimpleFIN.
- Documents in 15 languages, per client.
- Team accounts with roles and two-factor sign-in. Sensitive account and role changes ask for confirmation again (upstream 0.8.22).
- Several businesses under one login ([multiple-businesses.md](multiple-businesses.md)).
- AI assistants connect over MCP, read-only or read and write ([mcp.md](mcp.md)); webhooks for Zapier, Make and n8n ([webhooks.md](webhooks.md)).
- Import from FreshBooks ([importing-from-freshbooks.md](importing-from-freshbooks.md)).
- Backups and restore points (Settings, Backups) ([updating.md](updating.md)), and optional off-site backups to S3, R2 or Google Drive, restorable from Settings ([offsite-backups.md](offsite-backups.md)).
- Personal expenses, left out of profit and tax reports (upstream 0.8.11).
- A running timer that stays in step across tabs and devices (upstream 0.8.11).
- PDFs print Arabic, Hebrew, Hindi and Thai text (upstream 0.8.12).
- Single sign-on for team members through an outside sign-in provider (OIDC), off unless the owner sets it up; the owner can limit which email domains get an account ([oidc.md](oidc.md), upstream 0.8.15 and 0.8.25).
- Feedback window: opens a public GitHub issue form for upstream Freshbos with the page, version and browser filled in; the app itself sends nothing (upstream 0.8.16).
- Update banner: owners see when upstream has a new release (a daily check; `UPDATE_CHECK=off` stops it).
- Limits on how much text and how many rows can be saved ([limits.md](limits.md), upstream 0.8.24).
- Optional error tracking with Sentry, off unless `SENTRY_DSN` is set ([configuration.md](configuration.md#error-tracking-sentry)).

DFS changes on top of upstream: the DFS deployment record and the `cf` 1.2.0 pin (PR #1), the FusionBooks name (PR #2), this summary (PR #3), and the upstream catch-up (HQ 5970), and the brand name in the messages that catch-up brought in (HQ 6366), and the second upstream catch-up with its security fixes (HQ 6452), and the third, to release v0.8.18 (HQ 6601), and the fourth, to release v0.8.25, with one address only (HQ 8582). The full list is in [deploy-billing.md](deploy-billing.md#catching-up-with-upstream-freshbos).

Built but not switched on in our deployment: email, Stripe, PayPal, bank feeds (Plaid), Sentry, single sign-on, off-site backups (Google Drive needs `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET`) and admin import/backup routes are not set up. Source: [deploy-billing.md](deploy-billing.md#secrets-names-only).

## Not built yet

Planned, all developer tools, not features (HQ project 52, Kyle's yes on 18 Dec 2026, HQ 5965):

- Catch our copy up with upstream release v0.8.25 (HQ 8582): live after it merges and Kyle does the live update. The earlier catch-ups are merged.
- Sentry error reporting in development (HQ 5971).
- A name check for the Sentry error scrub (HQ 5972).
- A live Sentry check, waiting on Kyle's Sentry sign-up (HQ 5976).

Product features beyond upstream Freshbos: Not decided yet. This repo has no feature plan and no mockups; `design/app-process.json` holds only the end-to-end test command.
