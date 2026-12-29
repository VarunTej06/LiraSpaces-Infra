# liraspaces-prod

The prod environment. Its own code and state (`tfstate-prod` container, `liraspaces.tfstate`). It calls the same modules as [liraspaces-dev](../liraspaces-dev/README.md) with the same SKUs; see that README for what each call makes, the roles and the scan flow (names end in `-prod-cin`).

## How prod differs from dev (DESIGN.md, 30 Dec 2026)

- Public for now (Entra authentication only), except PostgreSQL, which has the one private endpoint. Private networking and Front Door come later.
- Key Vault: purge protection on, soft delete 90 days.
- Address `https://liraspaces.com`, Google sign-in on. DNS: A `@` to the Container Apps environment's static IP, TXT `asuid` with the verification id. After the first apply with the domain on, bind the certificate once: `az containerapp hostname bind -g rg-lira-prod-cin -n ca-lira-web-prod-cin --environment cae-lira-prod-cin --hostname liraspaces.com --validation-method HTTP`.
- `www.liraspaces.com` is added too (`enable_web_www_domain`): DNS CNAME `www` to the app's default address and TXT `asuid.www`; bind its certificate once with `--hostname www.liraspaces.com --validation-method CNAME`. The API allows only the apex origin, so sign-in from `www` needs a redirect (not done yet).
- Key Vault secrets made by hand: `google-client-secret`, `token-encryption-key` (32 random bytes, base64), `database-url`.
- The database is kept stopped. `aa-lira-ops-prod-cin` stops it at 18:00 IST every day; start it by hand (`az postgres flexible-server start -g rg-lira-prod-cin -n psql-lira-prod-cin`) to use the app and before any apply.

## Order

1. `liraspaces-foundation` applied for prod.
2. `terraform init`, then `apply -var-file=env/terraform.tfvars` with `create_container_apps = false`, `create_scan_subscription = false`, `bootstrap_public_access = true`.
3. Push `liraspaces-api:prod` and `liraspaces-web:prod` to `acrliraprodcin`, run the migration, write the secret `database-url` (dev README, steps 3 to 6).
4. Apply with `create_container_apps = true` and `create_scan_subscription = true`; set `web_default_origin`; apply again.
5. Deploy the Function code (dev README, scan pipeline section), set `bootstrap_public_access` back to false, apply, stop the database.
