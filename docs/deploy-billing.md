# DFS deployment: billing.digitalfusionstudios.com

Internal deployment record for the Digital Fusion Studios copy of Freshbos (HQ task 5822, Kyle's pick on 18 Dec 2026). Kyle's click steps are in a separate HTML page (`~/Downloads/freshbos-billing-setup.html`). This file never holds a secret value.

## Facts

| Fact               | Value                                                                                                                                                                                                                       |
| ------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Cloudflare account | Kyle's account, id `c116fb7e055d9e33993ced0ceaeb3697`                                                                                                                                                                       |
| Zone               | `digitalfusionstudios.com` (in the account; confirmed 18 Dec 2026)                                                                                                                                                          |
| Hostname           | `billing.digitalfusionstudios.com` (Worker Custom Domain)                                                                                                                                                                   |
| Worker             | `freshbos-billing` (`cloudflare.config.ts` `worker.name`)                                                                                                                                                                   |
| Database           | SQLite-backed Durable Object `FreshbosDatabaseDO`, instance `primary`, created by the first deploy                                                                                                                          |
| R2 bucket          | `freshbos-billing` (binding `FILES`), created empty 18 Dec 2026, location WNAM. Freshbos only                                                                                                                               |
| Other bindings     | `EMAIL` (send email, unused unless chosen), `AI` (Workers AI, unused unless chosen)                                                                                                                                         |
| Plain vars         | `ENVIRONMENT=production`, `APP_URL=https://billing.digitalfusionstudios.com`                                                                                                                                                |
| D1 / KV            | none                                                                                                                                                                                                                        |
| Auto-deploy        | none: Workers Builds is not connected, so a merge to `main` deploys nothing                                                                                                                                                 |
| First deploy       | 18 Dec 2026 15:52 UTC by Kyle (`pnpm run deploy` from this branch at `fdc4684`), version `d271662e-4b74-4769-8ce7-390173396c4d`                                                                                             |
| Custom Domain      | attached 18 Dec 2026 by Andrew (`cf_workers.py attach-domain --apply`), id `35bf250dcd44cc1d9a92b7388f30bbed2652e975`; HTTP 200 with a valid certificate at 15:55 UTC                                                       |
| Secret values      | 1Password, vault DFS Agents, item `Freshbos billing` (fields `SETTINGS_ENCRYPTION_KEY`, `SETUP_TOKEN`), made by Kyle                                                                                                        |
| Secrets set        | `SETTINGS_ENCRYPTION_KEY` and `SETUP_TOKEN`, 18 Dec 2026 17:33 UTC by Kyle (versions `0c429667-74b0-40aa-8714-6ad2d72642c9`, then `e0c73be6-eff8-455c-8fb8-e00b2cb9c294`, both Secret Change). Site answered 200 afterwards |

## Secrets (names only)

Set by Kyle from his Terminal: each value is read from the 1Password item straight into `pnpm exec cf workers secrets update NAME --type secret_text`, never shown. To check the names: dashboard, Workers & Pages, `freshbos-billing`, Settings, Variables and Secrets.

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
cf_workers.py check --url https://billing.digitalfusionstudios.com --no-noindex   # live app: noindex is not expected
```

`cf_workers.py` is the agency helper (`scripts/cf_workers.py` in dfs-agency). The attach fails if a DNS record named `billing` already exists; that record is Kyle's to look at.

## Rollback

- **Bad deploy:** wrangler is not in this repository's packages. Use the agency's copy (dfs-agency `cloudflare/previews`, wrangler 4.158.0), after `wrangler whoami` to refresh the login:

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
