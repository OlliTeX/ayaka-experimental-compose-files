# compose_cep — deployment of the Ayakalea/Overleaf build (branch uni-build-12A-2026)

Docker Compose stack for the University of Bremen Overleaf instance:
`overleafserver` (app), `git-bridge`, `overleafmongo`, `overleafredis`, `nginx`
(TLS proxy), four `seaweedfs-*` (S3-compatible storage), optional `check_users`.
Each service directory holds its compose override; the root `compose.yaml`
extends them. `env.sample` is the committable config template — copy it to
`.env` and fill in the `REDACTED` values. `.env`, `*/data/` and `*/log/` are
git-ignored: never commit credentials or runtime data.

## First-time setup (admin checklist)

1. `cp env.sample .env` and fill in every `REDACTED` value:
   - SMTP: `OVERLEAF_EMAIL_SMTP_HOST/PORT/SECURE/USER/PASS` (the authenticated
     route relays to external domains; the IP-trusted mailproxy route must keep
     USER/PASS unset).
   - OAuth client IDs/secrets per enabled integration (GitHub, GitLab, Gitea,
     Zotero, Mendeley, Dropbox, WebDAV, Nextcloud): create the provider apps
     first (step 2), then paste the IDs/secrets here.
   - Cipher passwords (`*_TOKEN_CIPHER_PASSWORD`, `*_CIPHER_PASSWORD`,
     `WEB_API_PASSWORD`, `OVERLEAF_INVITE_TOKEN_SECRET`,
     `OVERLEAF_SESSION_SECRET`, `LLM_KEY_SECRET`): one
     `openssl rand -hex 32` each, independent per variable.
   - S3: `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` for SeaweedFS.
2. Create the provider OAuth apps and register the redirect URIs (all under
   `https://texpreview.neuro.uni-bremen.de`):
   - GitHub sync: `/user/github-sync/oauth2/callback` (leave token expiry off)
   - GitLab sync: `/user/gitlab-sync/oauth2/callback`
   - Gitea sync: `/user/gitea-sync/oauth2/callback`
   - Dropbox: app console → `/user/dropbox/oauth/callback`
   - Zotero/Mendeley: client key/secret into `.env` (Zotero OAuth 1.0a).
3. Infrastructure: `./0_create_network.sh` (bridge 172.30.0.0/24), then bring
   the stack up (`up_*.sh` per service, or `docker compose up -d`).
   `0_create_s3_buckets.sh` creates the Overleaf buckets once SeaweedFS S3 is up.
4. Firewall: allow 80/443 inbound; Docker's DNAT'd traffic needs a ufw *route*
   allow for the published ports (default routed policy is deny).
5. TLS: `certbot.sh` (webroot) issues the certs; paths are wired via `.env`.

## Verifying a deployment

- `docker ps`: all services healthy; `curl -k https://<host>/login` → 200.
- git-bridge clone: username `git`, password = Personal Access Token
  (Account Settings; one-year validity). The account password never works for
  git — by design.
- Integrations UI: link Zotero/Mendeley/Dropbox/WebDAV per account.
- Mail: launchpad test send, then an activation mail from the admin user list.

## Day-2 operations

- Image updates: `docker compose pull <svc> && docker compose up -d <svc>`
  (compose tracks tags; the digest moves behind them).
- Backups: `mongodump` of `overleafmongo` (users, projects and the encrypted
  integration credentials live there); SeaweedFS data under `*/data/`.
- Secret rotation: new `openssl rand -hex 32` → `.env` → recycle the service.
- Logs: `logs_<service>.sh` helpers; app logs under `<service>/log/`.
- Cross-machine agent channel: pi-imap-messenger (this host answers as
  `overleaf-texpreview`, peer `psintern.neuro.uni-bremen.de`).

## Secret hygiene

`.env` holds every credential and is git-ignored; `env.sample` (committed)
carries `REDACTED` placeholders for all secret-shaped keys. Commit messages and
diffs are scanned before push — see the repo's secret-scanning hook/tooling.
