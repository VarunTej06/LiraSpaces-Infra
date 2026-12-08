# Session log

Detailed history by date, newest last. Read only when you need it. Current state is in [STATUS.md](STATUS.md); decisions are in [DESIGN.md](../DESIGN.md). No emails, IPs, secrets or billing details here.

## 1 to 4 Dec 2026: initial setup
- Owner's rules and layout confirmed (DESIGN.md section 0 and section 2). Public repository on GitHub Free.
- Versions pinned: Terraform 1.16.7, azurerm 5.15.0.
- Environments are dev and prod; no QA.
- `subscription_id` is a variable used by each provider block, kept in the tfvars.
- Resource local names must describe the resource, never `this`.
- `depends_on` on every module call once module provider blocks are removed; commented until then.
- Contact tags hold names, not emails. The delete lock is off while testing creates and destroys often.
- Network security group module added (2 Dec), with multiple ports and prefixes per rule.
- Owner's modules, `lira-state-bootstrap`, `liraspaces-foundation` and `liraspaces-dev` drafted on `feat/initial-setup`.

## 5 Dec 2026: remaining modules
- Owner decided: starting code for every module comes from the owner; friends deploy-test and fix it. That starting code is the one exception to one module per PR.
- Added: identity, key-vault, container-registry, postgresql-flexible (random 3.9.1), container-apps, log-analytics, app-insights, monitor-diagnostics, alerts, virtual-machine, communication-services, waf-policy, front-door, load-balancer. One commit per module. PR #1 merged.
- Found: azurerm 5 registers no resource providers by itself; a Key Vault secret takes at most 15 tags; purging a deleted test vault needs a subscription-level permission.
- Roles testers need beyond Contributor are listed in each module README (mainly Role Based Access Control Administrator and Key Vault Secrets Officer).
- Lira ticket updates attempted and postponed; nothing changed there.

## 5 Dec 2026: GitHub and Azure setup
- Merge method: merge commits only (no squash, no rebase); linear history off. Head branches deleted by hand. Committed to `main`.
- Ruleset on `main`: restrict deletions, block force pushes, require a pull request. Code owner review and status checks left off until `CODEOWNERS` and CI exist.
- Collaborator invites sent.
- Resource providers registered by the owner in the portal.
- Friends are to be invited as guests (not new users). An action group takes individual email addresses; the "Email Azure Resource Manager Role" type only reaches holders of a subscription role.
- Cost alerts: budgets cannot leave out credit usage; while the trial's spending limit is on, no real money is charged. A budget only warns.
- Cost action group goes in its own resource group, not the state or dev group: `rg-lira-sub-cost-cin`.
- Added `AGENTS.md` (shared AI rules, imported by `CLAUDE.md`), `docs/STATUS.md` and this log, to keep context without long chats.
- Owner decided: they apply the bootstrap and test only a few modules; friends test and fix the rest. The owner reviews their PRs with an AI assistant, looks for departures from the design or practices, and decides whether to have the PR fixed or the design updated.

## 6 Dec 2026: cost alerting, tester group and invites
- Owner decided: state bootstrap waits until guest invites, group, action group and budget are done.
- Cost alerting made by hand by the owner: action group `ag-lira-sub-cost-cin` in `rg-lira-sub-cost-cin` and budget `budget-lira-sub-cost-cin` (monthly, no filter, three actual and two forecast alerts, all linked to the action group). Tags applied to the group and action group and verified; recorded in DESIGN.md section 3.
- The owner is the budget's direct recipient and not in the action group, so no alert arrives twice (checked).
- Owner decided: one tester group only, `Team.App.LiraSpaces.DevOps` (security, assigned membership), granted access by the owner on `rg-lira-dev-cin`. No roles on it yet.
- Five friends invited as guests and added to the group; all pending acceptance at the last check. One more friend still to be invited.
- Owner reported MFA enabled for the invited users (not checked from the CLI; the security defaults setting could not be read).
- Entra guest invitations do not expire (Microsoft Learn).
- VibeDoctor blocked in this repo (local, uncommitted settings): it belongs to the app repository.
- Updated: DESIGN.md, AGENTS.md, CONTRIBUTING.md, README.md, STATUS.md, this log.
- Owner decided: `Team.App.LiraSpaces.DevOps` gets its roles on the subscription (not only `rg-lira-dev-cin`), because the friends work only on this project. Contributor cannot assign roles, so Role Based Access Control Administrator stays. Limits on the state, cost group and budget are working agreements. Updated DESIGN.md, AGENTS.md, CONTRIBUTING.md, README.md, STATUS.md.
- Owner decided: team Word documents live in the shared LiraSpaces Google Drive folder, not in the repository (binary files would grow it, and it is public). Testers have edit access to the folder. A tester writes the portal sign-in guide.
- Two Word guides written and saved to the owner's Downloads folder: GitHub setup (LS-INF-GH-001) and Azure access and cost alerting (LS-INF-AZ-001), with numbered screenshot placeholders.
- Updated: DESIGN.md section 9, AGENTS.md, CONTRIBUTING.md, README.md, STATUS.md.
- README.md got an "Access and team setup" section (GitHub rules, guest invites, group, roles, sign-in, cost alerts); CONTRIBUTING.md step 1 now lists the invitation, sign-in and cost-email steps.
- Owner decided: only the owner approves PRs. Added `.github/CODEOWNERS` (`* @VarunTej06`); the owner's own PRs merge with the ruleset bypass. Friends' branches are protected by agreement only. Updated DESIGN.md section 6, AGENTS.md, CONTRIBUTING.md, README.md, STATUS.md. Owner still switches on "Require review from Code Owners" after this is on `main`.
- Merged PR #2; deleted merged branches `docs/cost-alerting` and `feat/initial-setup`. Owner switched on Require review from Code Owners and created ruleset 2 `protect-work-branches`. Decided: branch names only `feat/`, `fix/`, `docs/`, enforced by ruleset 3 `restrict-other-branches` (owner creates). Updated DESIGN.md section 6, AGENTS.md, CONTRIBUTING.md, README.md, STATUS.md.
- Merged PR #3 (`docs/branch-rules`); owner created ruleset 3 `restrict-other-branches`. Updated DESIGN.md section 6 and STATUS.md.
- 7 Dec 2026: owner asked for Azure Firewall and WAF modules, written on `main` (not committed yet). Decided with the owner: WAF = a new Application Gateway module (the Front Door `waf-policy` stays); firewall SKU defaults to Basic. Added `azure-firewall` and `application-gateway` (22 modules). Both pass `fmt` and `validate` (checked in a scratch copy with the 1.16.7 pin relaxed, because only Terraform 1.12.2 is installed here). Not applied. Updated DESIGN.md (services table, structure, naming, open decision 3), README.md, STATUS.md, and the two module READMEs.
- 7 Dec 2026: owner asked for container instances, Function App, Logic App, App Service and AKS modules. Added `container-instances`, `function-app`, `logic-app` (Consumption), `app-service` and `aks` (27 modules). All pass `fmt` and `validate` (scratch copy with the 1.16.7 pin relaxed; only 1.12.2 installed). Not applied. AKS needed a `node_provisioning_profile` block that azurerm 5 requires. Owner asked for the work as several commits pushed straight to `main` (ruleset bypass). Updated DESIGN.md (services, layout, naming, decision 3), README.md, STATUS.md and the five module READMEs.
- 8 Dec 2026: owner asked for enterprise plans with VNet integration and private networking, private resources only (new DESIGN.md rule 27). Changed: `azure-firewall` (Premium default, Basic removed, Deny threat intelligence), `app-service` (P1v3, subnet required, public access removed), `function-app` (EP1, subnet required, `always_on` variable), `logic-app` (rewritten as Logic App Standard on a WS1 plan, because Consumption cannot join a VNet; HTTP triggers removed), `container-instances` (private address only), `aks` (Standard tier, three D4ds_v5 nodes over three zones, private API only, subnet required, `outbound_type`). All pass `fmt` and `validate` (scratch copy, pin relaxed). `application-gateway` and Front Door are left as the internet entry points; a private-only gateway needs a preview feature (not done). Updated DESIGN.md, AGENTS.md, README.md, STATUS.md, this log and six module READMEs.
- 8 Dec 2026: malware-scan pipeline for the attachments storage account (app repo ADR-0016). Agents wrote new modules `defender-storage`, `event-grid` (topic, queues `scan-results` and `scan-results-poison`, dead-letter, identity delivery) and `function-app-flex` (Flex Consumption, private, subnet delegated to Microsoft.App/environments; an agreed exception to rule 27), added the subnets to `liraspaces-foundation` (AzureFirewallSubnet, agw, aci, app, func, aks) and wired everything into `liraspaces-dev` (two-step apply: `create_scan_subscription` false first, then true). Queue name `scan-results`, setting prefix `ScanQueue`. Terraform 1.16.7 installed to `C:\Program Files\Terraform`; 1.12.2 and 1.9.8 removed. All validate; not applied. Azure CLI needed a new MFA login.
- 8 Dec 2026: owner decided one `function-app` module instead of two: `sku_name` picks the hosting plan, `FC1` creates the Flex Consumption app (`function-app-flex` merged and deleted; input `storage_account_name` replaced by `storage_account_id`; kind-specific inputs default to null and are validated against `sku_name`); `liraspaces-dev` calls it with `sku_name = "FC1"`. `storage-account` gained the variable `account_tier` (Standard or Premium). Validated with Terraform 1.16.7; not applied.
- 8 Dec 2026: owner allowed public resources for module testing until the later rework (enterprise plans unchanged, private stays the default, prod never sets it). Added `public_network_access_enabled` (app-service, function-app, logic-app), `ip_address_type` and optional `subnet_id` (container-instances), `private_cluster_enabled`, `authorized_ip_ranges` and optional `node_subnet_id` (aks), each with preconditions; standalone tfvars of the five modules now need no subnet. DESIGN.md rule 27 and the services table, AGENTS.md rule 7, README.md and the five module READMEs updated.
- 8 Dec 2026: owner decided to remove the provider block (and the `subscription_id` variable) from `resource-group`, `virtual-network`, `network-security-group` and `storage-account`, because they were tested through the bootstrap and foundation. The calls in `lira-state-bootstrap`, `liraspaces-foundation` and `liraspaces-dev` lost their `subscription_id` argument and got an active `depends_on`. Foundation: `special_subnets` (fixed-name subnets, keyed by name) replaced `azure_firewall_subnet_address_prefix`. Updated DESIGN.md, AGENTS.md, README.md, CONTRIBUTING.md, STATUS.md and the four module READMEs.

## 8 Dec 2026 (late): handover for Friday
- Bootstrap applied with local state (6 resources) after `az login` with MFA; re-plan: no changes. Terraform 1.16.7 installed (removed 1.12.2 and 1.9.8). Owner's IP passed as `TF_VAR_allowed_ip_addresses`, never written.
- Decisions: state layout stays one container per environment (`tfstate-dev` holds `foundation.tfstate` and `liraspaces.tfstate`); bootstrap variabilized (environment, role, lock, public access, shared keys, owner role, tags: values in `env/terraform.tfvars`, allowed values in descriptions); provider blocks removed from the four root-only modules; `depends_on` is the first attribute of a module block, above `source`; environment guard is a `terraform_data` marker (a `check` block comparing two values from one variable was useless); NSG: one per subnet, Azure default rules are built in, never shared across environments.
- Foundation: `special_subnets` map (fixed Azure names) replaces `azure_firewall_subnet_address_prefix`. Foundation state is local first via a git-ignored `backend_override.tf` (not created yet).
- Entra rehearsal app registration done by the owner (audience set in dev tfvars). Waiting for the Lira app Claude: internal API address for `API_BASE_URL`, queue message shape.
- Updated: DESIGN.md, AGENTS.md, README.md, CONTRIBUTING.md, PROMPT-initial-setup.md, STATUS.md, this log, module READMEs.
- 8 Dec 2026 (night): foundation dev applied with local state (override file, init -reconfigure; plan 33 to add; apply 33 added; re-plan no changes). Subnets, NSGs and `AzureFirewallSubnet` exist in `rg-lira-dev-cin`, so friends can use the subnet ids in the module tfvars. The VS Code Terraform extension showed a stale `subscription_id` error: restart its language server.
