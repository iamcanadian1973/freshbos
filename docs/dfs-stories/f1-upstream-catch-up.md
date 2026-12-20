---
title: "F1: catch our Freshbos fork up with upstream main"
type: chore
ticket: "HQ-5970"
created: "2026-12-20"
status: built
baseline_revision: "7891a6db1d350b14d8fb65bff74362c95504d10b"
route: oneshot
route_source: auto
risk: medium
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
context:
  - "docs/deploy-billing.md"
  - "docs/business-summary.md"
  - "AGENTS.md"
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Traces:** HQ 5970 (AC-5970-1, AC-5970-2); plan "app-dev-tools v1", Stories table row F1 (Kyle approved 18 Dec 2026, HQ 5965; David passed, HQ 5966).

**Problem:** Our fork (`iamcanadian1973/freshbos` main `7891a6db`) is 1302 commits behind upstream `github.com/wesbos/freshbos` main `89269ce9` (the plan said ~403; upstream kept moving). We lack his Sentry support (861fa5da, 30e6baad) that stories F2 to F4 build on.

**Approach:** One `git merge upstream/main` (no rebase) on `hq/task-5970`; resolve the 7 conflicts by taking his code and keeping our DFS lines (billing Worker, bucket, APP_URL; FusionBooks `APP_NAME`). Update our two DFS docs for what the merge brings. PR to main; never merge it.

Success signal: every REQ row below is green on the frozen head.

| ID    | Requirement (from F1 acceptance, AC-5970-1/2)                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| ----- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| REQ-1 | Our branch contains his commits 861fa5da and 30e6baad.                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| REQ-2 | Only our files differ from upstream main: the plan's five (cloudflare.config.ts, docs/deploy-billing.md, package.json, pnpm-lock.yaml, pnpm-workspace.yaml) plus the files our merged PRs #2 (FusionBooks name) and #3 (business summary) changed, plus this story file, plus upstream tests that this merge adapts to our name or fork (listed in Implementation Notes). Fact: PRs #2 and #3 merged after the plan was written, so "only five" is no longer reachable without undoing Kyle-approved work. |
| REQ-3 | His checks pass: `pnpm run check`, `pnpm test`, `pnpm run build`, `pnpm run size` (runs `cf deploy --dry-run`), both smoke tests and the e2e suite, as his `.github/workflows/ci.yml` runs them.                                                                                                                                                                                                                                                                                                           |
| REQ-4 | With no `SENTRY_DSN`, Settings does not say "Error tracking (Sentry) is on".                                                                                                                                                                                                                                                                                                                                                                                                                               |
| REQ-5 | No Sentry local start-up code or tunnel in the production build, and his `src/shared/error-scrub.test.ts` passes.                                                                                                                                                                                                                                                                                                                                                                                          |
| REQ-6 | DFS billing deployment kept: Worker `freshbos-billing`, R2 `freshbos-billing`, `APP_URL=https://billing.digitalfusionstudios.com` in production only.                                                                                                                                                                                                                                                                                                                                                      |
| REQ-7 | Shown name stays FusionBooks: `APP_NAME` is `FusionBooks`; every conflicted line that used `APP_NAME` on our side still does.                                                                                                                                                                                                                                                                                                                                                                              |
| REQ-8 | `docs/business-summary.md` and `docs/deploy-billing.md` match the merged code (new features, new bindings).                                                                                                                                                                                                                                                                                                                                                                                                |

**Never:** no deploy, no live site, no Sentry account or DSN, no secrets; no rebase; no F2/F3 work (no dfs-local-dev.ts, no tunnel, no name-check test); no edits to his files beyond conflict resolution.

</frozen-after-approval>

## Code Map

- `cloudflare.config.ts` -- conflict: keep his `ENVIRONMENT` (e2e aware) and `ASSETS`, keep our production-only `APP_URL` spread right after `ENVIRONMENT` (his later e2e `APP_URL` spread still overrides it in tests). Worker and bucket names auto-merged as ours.
- `src/client/pages/public-portal.test.tsx` -- conflict in imports: his import list plus our `APP_NAME` import.
- `src/server/freshbooks/import-job.ts` / `.test.ts` -- his new `note()` helper; our `APP_NAME` in the conflict message and its test.
- `src/server/ops/client-portal.ts` -- he moved the invite to `emailClientSignInLink`; take his. Re-home our `APP_NAME` lines only if that helper still types "Freshbos" in shown text from our old block (check).
- `src/server/ops/payment-refunds.ts` -- he refactored refunds per gateway; take his, use `APP_NAME` in the two messages our side had changed.
- `src/server/business-routing.ts` -- business #1 stays DO name `primary`, so the live data is still found; `FreshbosDirectoryDO` is new, copied from the database object on first start (his upgrade path, not ours).

## Design Notes

Rule for every conflict: his structure wins; our one-line DFS edits are re-applied on top. New "Freshbos" strings that upstream added outside conflicts are not changed here (fork rule: smallest diff); they go to deferred work and the manager.

## Verification

| REQ   | Check                                                                                                                                               | Expected                                                                                                                                 |
| ----- | --------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| REQ-1 | `git merge-base --is-ancestor 861fa5da HEAD && git merge-base --is-ancestor 30e6baad HEAD`                                                          | exit 0                                                                                                                                   |
| REQ-2 | `git diff --name-only upstream/main HEAD`                                                                                                           | exactly the listed set                                                                                                                   |
| REQ-3 | `pnpm run check`, `pnpm test`, `pnpm run build`, `pnpm run size`, smoke against `cf dev` and `vite preview`, `pnpm run e2e`                         | all pass                                                                                                                                 |
| REQ-4 | local dev with no DSN: page HTML has no `freshbos-error-tracking` meta; `src/client/lib/error-tracking.test.ts` passes; headless Settings check     | no "Error tracking (Sentry) is on"                                                                                                       |
| REQ-5 | `grep -rn -i -e spotlight -e 'tunnel:' src` and the same on `.cloudflare/output` after `pnpm run build`; `pnpm test src/shared/error-scrub.test.ts` | no hits in `src`; in the build, hits only inside the Sentry SDK's own code (it reads a `spotlight` or `tunnel` option nobody sets); pass |
| REQ-6 | `git diff upstream/main HEAD -- cloudflare.config.ts`; dry-run output                                                                               | names and APP_URL as listed                                                                                                              |
| REQ-7 | `grep APP_NAME` in the 7 resolved files; PR #2 tests in `pnpm test`                                                                                 | present; pass                                                                                                                            |
| REQ-8 | read both docs against README and config                                                                                                            | current                                                                                                                                  |

## Implementation Notes

Oneshot: our own written lines are conflict resolution plus two doc updates, well under 100; the 1302 upstream commits are merged, not written.

- Merge `git merge --no-ff upstream/main`; 7 conflicts resolved by the Design Notes rule: `cloudflare.config.ts` (his `ENVIRONMENT` and `ASSETS`, our production `APP_URL`), `public-portal.test.tsx`, `import-job.ts` and its test, `mcp/server.ts` (our `APP_ID` server name with his `APP_VERSION`), `client-portal.ts` (his `emailClientSignInLink`; our `APP_NAME` moved into its "Set APP_URL first" message, the same message PR #2 renamed), `payment-refunds.ts` (his gateway refactor; `APP_NAME` in its two messages).
- His new tests that typed the shown name now read `APP_NAME`, as PR #2 did: `src/client/lib/page-title.test.ts`, `src/server/offsite/offsite.test.ts`.
- `src/server/ops/system.test.ts`: his "update links" test assumes the build's repository is upstream or unknown; in any fork clone `vite.config.ts` reads the fork from `git remote`, so it failed. One marked `// DFS:` assertion now checks a URL falls back to the build's own repository instead of `null`. Worth reporting upstream (public issue: needs Kyle's yes).
- `src/shared/no-personal-data.test.ts` already failed on our main: `docs/business-summary.md` (PR #3) used the original author's name 4 times. Reworded; it passes.
- Docs: `docs/deploy-billing.md` gains the new bindings (`ASSETS`, `FreshbosDirectoryDO`), `BACKUP_TOKEN` and `SENTRY_DSN` rows, and a "Catching up with upstream Freshbos" section. `docs/business-summary.md` gains the upstream features (agreements, PayPal, several businesses, webhooks, off-site backups, Sentry).
- Not done (deferred, fork rule): upstream added many new messages that type "Freshbos"; they show as Freshbos, not FusionBooks, until a follow-up moves them to `APP_NAME`.
- Local env note: this shell exports a `GIT_CONFIG_COUNT` that breaks `git ls-files` inside the name check; run it with `env -u GIT_CONFIG_COUNT`.
- The e2e suite (new from upstream) typed the shown name in `e2e/global.setup.ts` (first-run heading) and `e2e/update-banner.spec.ts` (5 lines); both now read `APP_NAME`. Before this, global setup failed and none of the 155 specs ran.
- `src/scripts/lib/backup-file.ts`: the automatic merge left our `APP_NAME` import and upstream's new `FEEDBACK_URL` import as two lines from the same module; combined.
- REQ-4 was also checked with a temporary Playwright spec (never committed): as owner on `/settings`, no `freshbos-error-tracking` meta, no "Error tracking (Sentry) is on", no "Send test error". It passed with the full e2e run. Its fail side (with a DSN) is covered by `src/server/observability/sentry.test.ts` and `src/client/lib/error-tracking.test.ts`, not by the temporary spec.

## Review Triage Log

Quick lens, one reviewer subagent, on `2aa1b745` plus the uncommitted e2e fixes. 0 false, 0 maybe-false (one side note below).

- high, patch: e2e global setup waits for "Welcome to Freshbos" (REQ-3). Fixed (Implementation Notes).
- high, patch: `e2e/update-banner.spec.ts` types the name 5 times (REQ-3). Fixed.
- medium, patch: e2e fixes were uncommitted, so not in the candidate, and not listed under REQ-2. Committed, listed, new candidate declared.
- medium, patch: REQ-5 check matched upstream's FreshBooks import help text ("https tunnel") and its `|` broke the table. Narrowed and rewritten.
- medium, patch: `docs/deploy-billing.md` Rollback did not say that going back past a database update takes a Worker rollback plus a restore point. Added, with a backup-first line.
- low, patch: the "files that differ" list missed the adapted tests and the `// DFS:` line. Rewritten.
- low, patch: new settings (update check and banner, `STRIPE_PUBLISHABLE_KEY`, Sentry rates) missing from our docs. Added a row and a banner note.
- low, patch: `docs/business-summary.md` said "merged" under "Not built yet" and its DFS-changes line was short. Reworded.
- low, patch: duplicate import in `src/scripts/lib/backup-file.ts`. Combined.
- side note, deferred: the reviewer suspected Cloudflare may refuse a Worker rollback across the new Durable Object class. Not shown either way; upstream's `docs/updating.md` says rolling back past that update works. What would settle it: Cloudflare's rollback rules for `exports.durableObject` classes.
