# DFS deployment: billing.digitalfusionstudios.com

Internal deployment record for the Digital Fusion Studios copy of Freshbos (HQ task 5822, Kyle's pick on 18 Dec 2026). Kyle's click steps are in a separate HTML page (`~/Downloads/freshbos-billing-setup.html`). This file never holds a secret value.

## Facts

| Fact               | Value                                                                                              |
| ------------------ | -------------------------------------------------------------------------------------------------- |
| Cloudflare account | Kyle's account, id `c116fb7e055d9e33993ced0ceaeb3697`                                              |
| Zone               | `digitalfusionstudios.com` (in the account; confirmed 18 Dec 2026)                                 |
| Hostname           | `billing.digitalfusionstudios.com` (Worker Custom Domain)                                          |
| Worker             | `freshbos-billing` (`cloudflare.config.ts` `worker.name`)                                          |
| Database           | SQLite-backed Durable Object `FreshbosDatabaseDO`, instance `primary`, created by the first deploy |
| R2 bucket          | `freshbos-billing` (binding `FILES`), created empty 18 Dec 2026, location WNAM. Freshbos only      |
| Other bindings     | `EMAIL` (send email, unused unless chosen), `AI` (Workers AI, unused unless chosen)                |
| Plain vars         | `ENVIRONMENT=production`, `APP_URL=https://billing.digitalfusionstudios.com`                       |
| D1 / KV            | none                                                                                               |
| Auto-deploy        | none: Workers Builds is not connected, so a merge to `main` deploys nothing                        |

## Secrets (names only)

Set in the dashboard by Kyle: Workers & Pages, `freshbos-billing`, Settings, Variables and Secrets.

| Name                                                         | Now? | Purpose                                                                                    |
| ------------------------------------------------------------ | ---- | ------------------------------------------------------------------------------------------ |
| `SETTINGS_ENCRYPTION_KEY`                                    | Yes  | Encrypts secrets saved in Settings. Keep a copy in 1Password: a restore needs the same key |
| `SETUP_TOKEN`                                                | Yes  | Proves the owner on the first-run setup page and `/recovery`                               |
| `EMAIL_API_KEY`, `SMTP_*`                                    | No   | Email. Off on purpose: no sends until Kyle decides                                         |
| `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET`                 | No   | Online payments                                                                            |
| `PLAID_CLIENT_ID`, `PLAID_SECRET`, `FRESHBOS_ENCRYPTION_KEY` | No   | Bank feeds                                                                                 |
| `ADMIN_SEED_TOKEN`                                           | No   | Enables `/api/admin/*` (import, backup); leave unset when not in use                       |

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
cf_workers.py check --url https://billing.digitalfusionstudios.com
```

`cf_workers.py` is the agency helper (`scripts/cf_workers.py` in dfs-agency). The attach fails if a DNS record named `billing` already exists; that record is Kyle's to look at.

## Rollback

- **Bad deploy:** `wrangler deployments list --name freshbos-billing`, then `wrangler rollback <version-id> --name freshbos-billing`.
- **Take the address down:** `cf_workers.py remove-domain --hostname billing.digitalfusionstudios.com --apply`. This removes the Custom Domain and the DNS record Cloudflare made for it. The attach refuses when a `billing` record exists, so a successful attach means there was no older record to restore.
- **Remove everything:** remove the domain, then delete the Worker `freshbos-billing` (dashboard, Worker, Settings, Delete) and the bucket `freshbos-billing` (must be empty). Deleting the Worker deletes its database. Download a backup first (Settings, Backups) if any real data was entered.
- None of these touch any other Worker, bucket or DNS record.
