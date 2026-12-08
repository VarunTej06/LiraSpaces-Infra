# Status

Last updated: 8 Dec 2026 (end of day, after bootstrap and foundation dev were applied; resume on Friday 11 Dec). Short current state only; history is in [session-log.md](session-log.md), decisions in [DESIGN.md](../DESIGN.md).

## Who does what
- Owner: applies bootstrap, foundation and the dev root; reviews every friend's PR with an AI assistant (see `AGENTS.md`, "Reviewing a friend's PR").
- Friends: deploy-test single modules from their own module folder with local state, then destroy (rules in `CONTRIBUTING.md`, section 6).

## Done
- **Bootstrap applied (8 Dec)**, local state: `rg-lira-tfstate-shared-cin`, storage account `saliratfstatesharedcin` (shared keys off, firewall Deny + owner IP) and containers `tfstate-bootstrap`, `tfstate-dev`, `tfstate-prod`, plus the owner's Storage Blob Data Contributor role. A re-plan shows no changes. The state is the git-ignored `lira-state-bootstrap/terraform.tfstate` (the only record: keep it). All values come from `env/terraform.tfvars` (no hard-coded names).
- **Foundation (dev) applied on 8 Dec**, local state (`liraspaces-foundation/terraform.tfstate`, git-ignored, via a git-ignored `backend_override.tf`): 33 resources: `rg-lira-dev-cin`, `vnet-lira-dev-cin` (10.10.0.0/16), 9 subnets (pe, vm, agents, cae, agw, aci, app, func, aks) plus `AzureFirewallSubnet`, 9 NSGs (only agw has rules). A re-plan shows no changes. Prod is not applied. A `terraform_data` marker makes plan fail when the state belongs to another environment.
- **Module changes (8 Dec):** enterprise plans, private by default with a test-only public switch (DESIGN.md rule 27); one `function-app` module (`sku_name` EP/P/FC1); `storage-account` has `account_tier`; new modules `defender-storage`, `event-grid`; `resource-group`, `virtual-network`, `network-security-group`, `storage-account` have no provider block (root-only) and the roots have an active `depends_on`, first attribute of the module block, above `source`.
- **Malware-scan pipeline (ADR-0016) coded in `liraspaces-dev`, not applied:** Defender for Storage on the attachments account only, Event Grid topic to queue `scan-results` (poison queue `scan-results-poison`), Flex Consumption function (setting prefix `ScanQueue`), roles, alerts. Entra audience for the rehearsal API is set in the dev tfvars.
- 29 modules in `infra-modules/`; `fmt` and `validate` pass on Terraform 1.16.7 (now installed at `C:\Program Files\Terraform`; older versions removed). None of the service modules has been deployed. `tflint`, `trivy` and `checkov` have not been run.
- GitHub: rulesets 1-3 and CODEOWNERS (owner only) done; main is pushed with the owner's bypass. Azure: cost alerting, action group and budget done (6 Dec).

## Next, in order (Friday)
1. `az login --tenant <tenant> --scope https://management.core.windows.net//.default`, then the same with `--scope https://graph.microsoft.com/.default` (MFA; plain `az login` fails). Set `TF_VAR_allowed_ip_addresses='["<ip>"]'` (never committed).
2. (Done 8 Dec) Foundation dev applied. Later: for the migration demo delete `backend_override.tf` and run `terraform init -migrate-state -backend-config="container_name=tfstate-dev"`.
3. Register providers: `Microsoft.Web`, `Microsoft.ContainerInstance`, `Microsoft.Logic`, `Microsoft.ContainerService`, `Microsoft.EventGrid`, `Microsoft.Security` (check which are already registered).
4. Fill the dev ids in `CONTRIBUTING.md`; give `Team.App.LiraSpaces.DevOps` its roles (Contributor done; add Role Based Access Control Administrator if not yet).
5. Dev root (`liraspaces-dev`): placeholders to set first: `API_BASE_URL` (waiting for the Lira app answer: internal Container Apps address vs Front Door), `TF_VAR_alert_email_receivers`. Two-step apply: `create_scan_subscription = false`, apply, then `true`, apply. Needs Security Admin or Owner for Defender; the Application Insights connection string is still unwired (no output in `app-insights`).
6. State migration demo (owner's plan, with colleagues): bootstrap with `terraform init -migrate-state`; foundation with a different method (e.g. recreate the state with imports). Keep the local state files until done.
7. Testers started 8 Dec (first eight modules: key-vault, container-registry, postgresql-flexible, virtual-machine, container-apps, log-analytics, app-insights, monitor-diagnostics). Branches `feat/<resource-name>-test`. Friends' PRs: review each with the checklist; protect against modifying bootstrap/foundation (agreement only).

## Open items
- Friends' testing rules (also in `CONTRIBUTING.md`): one module at a time for `function-app`, `logic-app` and `app-service` (they share `snet-lira-app`: one plan per subnet); give each tester a different `role` value (names clash); `storage-account` cannot be tested alone (create a test account by hand); private resources cannot be reached from laptops; premium plans bill by the hour: destroy at once.
- Lira app answers still needed: queue message shape on the first run; internal address for `API_BASE_URL` and whether `/internal/*` needs routing through Front Door (DESIGN.md open decision).
- Unconfirmed until a real deploy: Defender publishing to a private Event Grid topic, role scopes on queues/containers, Flex subnet delegation, AKS node quota (12 cores), firewall Premium cost.
- Front Door Standard cannot reach internal Container Apps; private DNS zones not in the foundation; no private endpoints yet for the storage accounts or the Function.
- Hard-coded values remain in `liraspaces-foundation` (`TerraformRoot` tag etc.): variabilize like the bootstrap if wanted.
- Owner to confirm the last friend (guest invite, group, action group, MFA); screenshots in the two Word guides; send the WhatsApp message to testers; test notification from the action group.
- No PR template, Dependabot config, pre-commit or CI workflows; Dependabot alerts, secret scanning and push protection not confirmed on.
- `NetworkWatcherRG` (with `NetworkWatcher_centralindia`) is created by Azure itself when the first VNet appears in a region. It is not in Terraform state, has a fixed name and no tags; leave it alone and do not delete it (flow logs use it later).
- Trial subscription: limited credit and time; destroy after each test. Lira tickets not assigned for the newer modules.
