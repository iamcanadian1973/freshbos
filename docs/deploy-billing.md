# DFS deployment: billing.digitalfusionstudios.com

Internal deployment record for the Digital Fusion Studios copy of Freshbos (HQ task 5822, Kyle's pick on 18 Dec 2026). Kyle's click steps are in a separate HTML page (`~/Downloads/freshbos-billing-setup.html`). This file never holds a secret value.

## Facts

| Fact               | Value                                                                                                                                                                                                                                                                                                                                                                            |
| ------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Cloudflare account | Kyle's account, id `c116fb7e055d9e33993ced0ceaeb3697`                                                                                                                                                                                                                                                                                                                            |
| Zone               | `digitalfusionstudios.com` (in the account; confirmed 18 Dec 2026)                                                                                                                                                                                                                                                                                                               |
| Hostname           | `billing.digitalfusionstudios.com` (Worker Custom Domain)                                                                                                                                                                                                                                                                                                                        |
| Worker             | `freshbos-billing` (`cloudflare.config.ts` `worker.name`)                                                                                                                                                                                                                                                                                                                        |
| Database           | SQLite-backed Durable Object `FreshbosDatabaseDO`, instance `primary`, created by the first deploy                                                                                                                                                                                                                                                                               |
| R2 bucket          | `freshbos-billing` (binding `FILES`), created empty 18 Dec 2026, location WNAM. Freshbos only                                                                                                                                                                                                                                                                                    |
| Other bindings     | `EMAIL` (send email, unused unless chosen), `AI` (Workers AI, unused unless chosen), `ASSETS` (the app's static files; the PDF writer reads its fonts). Since the upstream catch-up (HQ 5970): a second Durable Object, `FreshbosDirectoryDO`, holds sign-in data and the business list; it copies them from the database on its first start, and business #1 stays at `primary` |
| Plain vars         | `ENVIRONMENT=production`, `APP_URL=https://billing.digitalfusionstudios.com`                                                                                                                                                                                                                                                                                                     |
| D1 / KV            | none                                                                                                                                                                                                                                                                                                                                                                             |
| Auto-deploy        | none: Workers Builds is not connected, so a merge to `main` deploys nothing                                                                                                                                                                                                                                                                                                      |
| First deploy       | 18 Dec 2026 15:52 UTC by Kyle (`pnpm run deploy` from this branch at `fdc4684`), version `d271662e-4b74-4769-8ce7-390173396c4d`                                                                                                                                                                                                                                                  |
| Custom Domain      | attached 18 Dec 2026 by Andrew (`cf_workers.py attach-domain --apply`), id `35bf250dcd44cc1d9a92b7388f30bbed2652e975`; HTTP 200 with a valid certificate at 15:55 UTC                                                                                                                                                                                                            |
| Secret values      | 1Password, vault DFS Agents, item `Freshbos billing` (fields `SETTINGS_ENCRYPTION_KEY`, `SETUP_TOKEN`), made by Kyle                                                                                                                                                                                                                                                             |
| Secrets set        | `SETTINGS_ENCRYPTION_KEY` and `SETUP_TOKEN`, 18 Dec 2026 17:33 UTC by Kyle (versions `0c429667-74b0-40aa-8714-6ad2d72642c9`, then `e0c73be6-eff8-455c-8fb8-e00b2cb9c294`, both Secret Change). Site answered 200 afterwards                                                                                                                                                      |

## Secrets (names only)

Set by Kyle from his Terminal: each value is read from the 1Password item straight into `pnpm exec cf workers secrets update NAME --type secret_text`, never shown. To check the names: dashboard, Workers & Pages, `freshbos-billing`, Settings, Variables and Secrets.

| Name                                                         | Now? | Purpose                                                                                                                                                                                                 |
| ------------------------------------------------------------ | ---- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `SETTINGS_ENCRYPTION_KEY`                                    | Yes  | Encrypts secrets saved in Settings. Keep a copy in 1Password: a restore needs the same key                                                                                                              |
| `SETUP_TOKEN`                                                | Yes  | Proves the owner on the first-run setup page and `/recovery`                                                                                                                                            |
| `EMAIL_API_KEY`, `SMTP_*`                                    | No   | Email. Off on purpose: no sends until Kyle decides                                                                                                                                                      |
| `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET`                 | No   | Online payments                                                                                                                                                                                         |
| `PLAID_CLIENT_ID`, `PLAID_SECRET`, `FRESHBOS_ENCRYPTION_KEY` | No   | Bank feeds                                                                                                                                                                                              |
| `ADMIN_SEED_TOKEN`                                           | No   | Enables `/api/admin/*` (import, backup); leave unset when not in use                                                                                                                                    |
| `BACKUP_TOKEN`                                               | No   | Only for `pnpm run backup` (export), cannot restore                                                                                                                                                     |
| `SENTRY_DSN`                                                 | No   | Error tracking (added upstream, HQ 5970). Off until Kyle adds it (plan story K, after F1 to F3 are deployed)                                                                                            |
| Other optional settings                                      | No   | Everything else in [configuration.md](configuration.md#environment-variables-and-secrets), for example `STRIPE_PUBLISHABLE_KEY`, `SENTRY_SAMPLE_RATE`, `FRESHBOS_REPOSITORY` and `UPDATE_CHECK` (below) |

## Deploy

From a clone of this branch, logged in to Cloudflare with `pnpm exec cf auth login`:

```sh
pnpm install --frozen-lockfile
pnpm exec cf deploy --dry-run   # build check, sends nothing
pnpm run deploy                  # creates or updates the freshbos-billing Worker
```

Then attach the hostname once (Cloudflare makes the DNS record and certificate):

```sh
cf_workers.py attach-domain --hostname billing.digitalfusionstudios.com --worker freshbos-billing          # dry run
cf_workers.py attach-domain --hostname billing.digitalfusionstudios.com --worker freshbos-billing --apply
cf_workers.py check --url https://billing.digitalfusionstudios.com --no-noindex   # live app: noindex is not expected
```

`cf_workers.py` is the agency helper (`scripts/cf_workers.py` in dfs-agency). The attach fails if a DNS record named `billing` already exists; that record is Kyle's to look at.

## Rollback

- **The update from 0.2.0 (HQ 6603):** use `scripts/dfs-live/` and the plan in [dfs-stories/6603-live-update-plan.md](dfs-stories/6603-live-update-plan.md). Cloudflare's Rollback cannot undo it, because it adds the Durable Object `FreshbosDirectoryDO`.
- **Bad deploy with no Durable Object class change:** wrangler is not in this repository's packages. Use the agency's copy (dfs-agency `cloudflare/previews`, wrangler 4.158.0), after `wrangler whoami` to refresh the login. If the deploy also updated the database, restore the restore point afterwards (Settings, Backups; [updating.md](updating.md), "Going back to an older version").

  ```sh
  W="/Users/kylerumble/Digital Fusion Studios/agency/cloudflare/previews/node_modules/.bin/wrangler"
  "$W" whoami
  "$W" deployments list --name freshbos-billing
  "$W" rollback <version-id> --name freshbos-billing
  ```

- **Take the address down:** `cf_workers.py remove-domain --hostname billing.digitalfusionstudios.com --apply`. This removes the Custom Domain and the DNS record Cloudflare made for it. The attach refuses when a `billing` record exists, so a successful attach means there was no older record to restore.
- **Remove everything:** remove the domain, then delete the Worker `freshbos-billing` (dashboard, Worker, Settings, Delete) and the bucket `freshbos-billing` (must be empty). Deleting the Worker deletes its database. Download a backup first (Settings, Backups) if any real data was entered.
- None of these touch any other Worker, bucket or DNS record.

## Sign-in left on this Mac

The `cf` CLI sign-in Kyle approved on 18 Dec 2026 has wide scopes (DNS, billing and more). Sign it out when it is no longer needed: `pnpm exec cf auth logout`.

## Catching up with upstream Freshbos

`upstream` is `https://github.com/wesbos/freshbos`. Bring his `main` in with a merge on a branch and a PR, never a rebase: `git fetch upstream && git merge upstream/main`. Merging the PR changes nothing live; Kyle deploys as usual.

- Last catch-up: HQ 8582, his release v0.8.25, `2e15129188415609e4f024f167a36c4e3de98ec2` (29 Dec 2026). Before deploying it: take a fresh backup. Business database migrations 64 and 65 run by themselves on first use: 64 fills in the client on old Tips and Card Rounding income; 65 marks imported team members who never signed in as not invited, and an imported owner who never signed in becomes an admin. Neither changes an amount. Sign-in (directory) migrations 10 and 11 also run by themselves. No new secret or setting is required. `pnpm run deploy` now switches the database to the new code at once (`--durable-objects-code-update-mode immediate`).
- We use one address (HQ 8582): `cloudflare.config.ts` sets `workersDev` and `previewUrls` to `false`. `scripts/dfs-live/check-address.mjs` checks what the build made, as part of `pnpm run size` and in `live.sh` before it sends anything.
- Catch-up before that: HQ 6601, his release v0.8.18, `c191ec683be83b6c7a34779b2935e1f6429072c4` (21 Dec 2026). Before deploying it: take a fresh backup. No new business database migration (still 63); sign-in (directory) database migration 9 adds four empty tables for single sign-on and runs by itself on first use. On each business's first start, members made inactive before 0.8.10 also lose their connected apps and tokens. Behaviour changes are in his release notes for v0.8.14 to v0.8.18. No new secret or setting is required.
- Before that: HQ 6452, his `main` at `b21e0f3048c7bd91388091f158124797813a98e9` (21 Dec 2026, version 0.8.13 plus later fixes). Before deploying it: take a fresh backup; business database migrations 61 to 63 run by themselves on first use. Behaviour changes are in his release notes for v0.8.9 to v0.8.13 ("Before you update"). Google Drive backups need two new optional secrets, `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET`; nothing new is required.
- First catch-up: HQ 5970, his `main` at `89269ce9cdedcffd4e68aba35d3cca37fcfc006d` (20 Dec 2026, version 0.8.8).
- Files that differ from his on purpose: `cloudflare.config.ts` (Worker and bucket names, `APP_URL`, one address), `package.json` (also the address check in `size`), `pnpm-lock.yaml` and `pnpm-workspace.yaml` (our `cf` 1.2.0), `AGENTS.md` (business summary link), this file, `docs/business-summary.md`, `docs/dfs-stories/`, the FusionBooks name (`src/shared/app-info.ts` plus the messages and tests that read `APP_NAME`, `public/manifest.webmanifest`, `public/sw.js` and `src/shared/brand-name.test.ts`; PR #2, HQ 5970 and HQ 6366), and fork-only test lines marked `// DFS:` in `src/server/ops/system.test.ts` and `src/server/pdf-complex-scripts.test.ts` (PDF hashes that carry our name). `git diff --name-only upstream/main HEAD` lists them all.
- Two fault mends of ours (HQ 8582), to keep when his code changes these places:
  - A mail password or API key of only spaces counts as no new one: `writeSettingsSection` in `src/server/settings-store.ts`, test `src/server/dfs-blank-secret.test.ts`.
  - The Sent Emails notice about a client's comment is matched by the kind of document, not the number alone: `src/server/notifications/notification-emails.ts` (the queue keeps `notification:<kind>`), `src/server/services/email-service.ts` (`document_type`), `src/server/ops/record-scope.ts`, test `src/server/ops/dfs-comment-email-kind.test.ts`.
- Expect conflicts where his new code rewrites a message we changed to `APP_NAME`. Take his code and put `APP_NAME` back in that message.
- His new messages that people see and say "Freshbos" fail `src/shared/brand-name.test.ts`. Move each one to `APP_NAME` in the catch-up. Internal names (headers, PDF font names, log keys, comments) are allowed by that test and stay.
- The "Update Freshbos" workflow in `.github/workflows/` would do this weekly, but GitHub Actions has not run on this fork.
- The app checks upstream releases once a day and shows owners an update banner. Its Update button links to this fork's update pull request and workflow (the build reads `git remote get-url origin`), which don't exist here. Updates still come through this merge and Kyle's deploy. `UPDATE_CHECK=off` turns the check off; not set today.
