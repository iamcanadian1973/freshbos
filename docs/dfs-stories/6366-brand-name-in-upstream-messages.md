---
title: "HQ 6366: user-visible brand name comes from APP_NAME"
type: chore
ticket: ""
created: "2026-12-20"
status: built
baseline_revision: "3906cedb15a96c66948033aeb9e0081511f077ed"
route: full
route_source: auto
risk: low
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
context: [src/shared/app-info.ts, AGENTS.md]
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Traces:** AC-6366-1, AC-6366-2 (HQ task 6366; Tim's decision A, HQ log 75216)

**Problem:** The upstream catch-up (PR #4) brought in messages people can see (screens, emails, errors, PDF metadata, the installed-app name) that still say "Freshbos". FusionBooks shows its name everywhere, kept in one setting.

**Approach:** Every user-visible message reads `APP_NAME` from `src/shared/app-info.ts` (the one brand setting) instead of typing a name. A guard test parses the source and fails when a string or JSX text people can see contains "Freshbos" again. Internal names stay.

## Boundaries & Constraints

**Always:** Name comes from `APP_NAME`; only made-up data in tests; every gate in the HQ prompt passes on the PR head.

**Never:** Rename internal identifiers: `X-Freshbos-*` request headers, `Freshbos-Signature/-Event/-Event-Id/-Delivery` webhook headers (a contract webhook receivers verify), `FreshbosPDF*` embedded font names (baked into font files by scripts/build-pdf-fonts.py), type/function names, Durable Object class names, `APP_ID`, `__FRESHBOS_*__` defines. Never change log-only text (console.* calls; "[Freshbos]" log keys) or code comments, SQL comments. Never change text that names the upstream project itself (scripts/update-freshbos.sh, .github workflows, UpdateBanner "Update Freshbos" PR wording, the "latest Freshbos release" check). No deploy.

## I/O & Edge-Case Matrix

| ID         | Scenario           | Input / State                                                                                    | Expected Output / Behavior                                     | Error Handling       |
| ---------- | ------------------ | ------------------------------------------------------------------------------------------------ | -------------------------------------------------------------- | -------------------- |
| AC-6366-1a | user-visible text  | any string literal, template part or JSX text under src/ or public/sw.js outside console.* calls | contains no "Freshbos" except the allowed internal identifiers | test names file:line |
| AC-6366-1b | planted regression | a new message typed with "Freshbos"                                                              | guard test fails                                               | —                    |
| AC-6366-1c | static PWA files   | public/manifest.webmanifest name/short_name, public/sw.js fallback title                         | equal APP_NAME                                                 | test fails on drift  |
| AC-6366-1d | internal ids       | X-Freshbos-Business header, Freshbos-Signature, FreshbosPDFSans                                  | still allowed, unchanged                                       | —                    |

</frozen-after-approval>

## Code Map

- `src/shared/app-info.ts` -- `APP_NAME = "FusionBooks"`, the one brand setting. Reuse; do not edit.
- User-visible strings to switch to `${APP_NAME}` (import from shared/app-info): `src/importers/records.ts` 402-423 (`why:` text shown by import-job 802); `src/server/freshbooks/import-job.ts` 802; `src/server/agreements/agreements.ts` 864; `src/server/runtime/database-do.ts` 649 (backup `source`); `src/server/observability/sentry.ts` 111 and `src/client/lib/sentry-browser.ts` 71 (test error seen in Sentry); `src/server/ops/virtual-terminal.ts` 592; `src/server/ops/business.ts` 181; `src/server/offsite/run.ts` 363; `src/server/offsite/encryption.ts` 209, 212; `src/server/notifications/notification-emails.ts` 2014; `src/server/services/pdf-service.ts` 2322, 2336 (PDF Producer); `src/server/payments/saved-cards.ts` 777; `src/shared/currencies.ts` 166; `src/shared/mcp-connect.ts` 38, 62; client: `charge-card-modal.tsx` 709, `push-settings.tsx` 34, `theme-control.tsx` 53, `refund-payment-modal.tsx` 231, `lib/pwa.ts` 118, `pages/settings.tsx` 2841, 2905, `pages/import-freshbooks.tsx` 691, `pages/saved-card.tsx` 357, `pages/notification-settings.tsx` 273.
- `public/manifest.webmanifest`, `public/sw.js` 94 -- static files served as-is; cannot import. Set to "FusionBooks" and pin to APP_NAME by test.
- Tests asserting old text: `src/server/payments/saved-cards.test.ts` 603, `src/server/offsite/encryption.test.ts` 94, `src/client/lib/sentry-browser.test.ts` 44 -- update to APP_NAME.
- `src/shared/no-personal-data.test.ts` -- pattern for a repo-scanning vitest test.

## Tasks & Acceptance

**Execution:**

- [ ] `src/shared/brand-name.test.ts` -- new guard test (write first, see it fail): parse src/**/*.{ts,tsx} (not tests) and public/sw.js with the TypeScript compiler API; collect StringLiteral, NoSubstitutionTemplateLiteral, template head/middle/tail and JsxText not inside a `console.*` call; strip SQL `--` comment lines only in SQL queries (a sql`` template or the query passed to `.prepare`/`.exec`, fix round 1); remove allowed internal identifiers; fail listing file:line for any remaining "Freshbos". Also assert manifest name/short_name and sw.js fallback equal APP_NAME.
- [ ] Each Code Map file -- replace the typed name with `${APP_NAME}` -- one brand setting.
- [ ] Three tests above -- expect APP_NAME text.
- [ ] `docs/business-summary.md` -- one line only if it lists brand handling; else leave.

**Acceptance Criteria:**

- AC-6366-1: WHEN the guard test runs, the system shall report no user-visible "Freshbos", and shall fail when one is planted.
- AC-6366-2: WHEN check, unit tests, build, cf deploy dry run, both smoke tests, e2e and the error-scrub test run on the PR head, each shall pass.

## Implementation Notes

- Implemented directly, not by a subagent: the Orca worker rule allows no helper workers, and step 3 allows direct work when none is available.
- Guard test written first: red on 3906cedb with 34 hits in 24 files plus manifest and sw.js; green after.
- Extra hits the test found beyond the Code Map: `src/scripts/export-d1-seed.ts` 282 (a comment inside the generated upload script's template string, so the operator sees it) now reads APP_NAME; `src/scripts/bench-memory.ts` names the Durable Object class, so DO class names joined the test's internal list.
- Docs: `docs/deploy-billing.md` (fork file list, catch-up note now says the guard test flags new upstream messages) and `docs/business-summary.md`.

## Design Notes

Static PWA files (manifest, service worker) are served from public/ untouched, so they can't read APP_NAME. Generating them through a Vite plugin or a Worker route would add new moving parts in files upstream also edits, which defeats "clash only on the one setting". Chosen: type "FusionBooks" there once and pin it to APP_NAME with the guard test, so a rename that misses them fails the test. Log keys ("[Freshbos]") are internal per the brief and stay.

## Verification

**Commands:**

- `pnpm exec vp test run src/shared/brand-name.test.ts` -- expected: red on baseline, green after.
- `pnpm run check` -- pass
- `pnpm test` -- pass
- `pnpm run build` -- pass
- cf deploy dry run, both smoke tests, `pnpm run e2e`, `src/shared/error-scrub.test.ts` -- pass (exact scripts from package.json).
