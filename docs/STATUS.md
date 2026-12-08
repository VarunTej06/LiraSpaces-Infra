# Status

Last updated: 8 Dec 2026. Short current state only; history is in [session-log.md](session-log.md), decisions in [DESIGN.md](../DESIGN.md).

## Who does what
- Owner: applies the bootstrap (and foundation), tests at most a few other modules, reviews every friend's PR with an AI assistant (see `AGENTS.md`, "Reviewing a friend's PR").
- Friends: deploy-test and fix all the other modules.

## Done
- 8 Dec: owner decided enterprise plans and private resources by default (DESIGN.md rule 27); later the same day a test-only public switch was added (see next line). Changed azure-firewall (Premium), app-service (P1v3), function-app (EP1), logic-app (rewritten as Logic App Standard), container-instances and aks (private by default, Standard tier, three zones). Not committed yet. These are far more expensive: the trial credit lasts only a few hours of testing.
- 8 Dec: owner decided ONE function-app module: `sku_name` chooses the plan, `FC1` gives Flex Consumption (the separate Flex module was merged in and deleted; `storage_account_name` became `storage_account_id`). `storage-account` has a new variable `account_tier` (Standard or Premium). Not committed yet.
- 8 Dec: owner allowed public resources FOR TESTING until the later rework: `public_network_access_enabled` (app-service, function-app both kinds, logic-app), `ip_address_type` Public/None (container-instances), `private_cluster_enabled = false` + `authorized_ip_ranges` (aks). Default stays private, subnets are optional (a precondition requires them when private), env/terraform.tfvars of the five modules are public standalone test values (aks: one node), prod must never set them. Enterprise plans unchanged. Not committed yet.
- 27 modules in `infra-modules/` written (`azure-firewall`, `application-gateway`, `container-instances`, `function-app`, `logic-app`, `app-service` and `aks` added 7 Dec, committed straight to `main` with the owner's bypass). `fmt` and `validate` pass. **None has been deployed.** `tflint`, `trivy` and `checkov` have not been run.
- PR #1 merged into `main`.
- GitHub: ruleset on `main` created; collaborator invites sent. Merge commits only; head branches deleted by hand.
- Azure: all 13 resource providers the first 20 modules need are registered (checked 5 Dec). The modules added on 7 Dec also need `Microsoft.Web`, `Microsoft.ContainerInstance`, `Microsoft.Logic` and `Microsoft.ContainerService`: the owner registers them before testing those modules.
- Azure: cost alerting made by hand: `rg-lira-sub-cost-cin` and action group `ag-lira-sub-cost-cin` (email rows added), both tagged; subscription budget `budget-lira-sub-cost-cin` created and checked; recorded in DESIGN.md (6 Dec).

- Documents: two Word guides written (GitHub setup; Azure access and cost alerting) and kept in the shared LiraSpaces Drive folder, not in this repository (DESIGN.md section 9). A tester writes the Azure portal sign-in guide.

## Next, in order
1. Owner confirms the last friend: invite as guest, add to `Team.App.LiraSpaces.DevOps` and to the action group, enable MFA, check the GitHub invite.
2. Owner pastes screenshots into the two Word guides (placeholders are numbered) and uploads them to the Drive folder; confirm the billing Reader role name and whether the two planned roles are assigned.
3. Send the WhatsApp message to the testers (kept outside this repository).
4. Friends accept the Azure and GitHub invites (five Azure invites pending at the last check).
5. Send a test notification from the action group (not confirmed as done).
6. Apply `lira-state-bootstrap` (plan shown first; the owner's IP is passed as `TF_VAR_allowed_ip_addresses`), then move its state to Azure.
7. Apply `liraspaces-foundation` for dev, which creates `rg-lira-dev-cin`.
8. Give `Team.App.LiraSpaces.DevOps` its roles on the subscription (owner decided 6 Dec; can be done now); fill the dev ids table in `CONTRIBUTING.md`. Consider switching on the state group lock once the bootstrap is tested.
9. Friends deploy-test modules, one module per PR; the owner reviews each PR for departures from the design.

State bootstrap and foundation not applied (as of 5 Dec). Owner decided: bootstrap waits until invites and groups are done too (action group and budget are done).

## Open items
- Rulesets done (6 Dec): `main` (code owner review on), `protect-work-branches` (no delete or force-push on `feat/*`, `fix/*`, `docs/*`) and `restrict-other-branches` (only those prefixes can be created; admin bypass). Not yet tested with a friend's account.
- No PR template, Dependabot config, pre-commit or CI workflows yet (so no required status checks).
- Dependabot alerts, secret scanning and push protection: advised, not confirmed as switched on.
- Front Door Standard cannot reach internal Container Apps: design decision needed.
- Private DNS zones are not yet in the foundation.
- `app-insights` and `log-analytics` secure defaults may need local auth or public access set in the roots.
- Some module test values use real dev names: one tester at a time, destroy afterwards.
- The subscription is a trial with limited time and credit: destroy after each test. Some services may be restricted on it (Front Door possibly; not verified).
- Lira tickets: update postponed by the owner. Modules without a ticket: network-security-group, communication-services, front-door, waf-policy, load-balancer, azure-firewall, application-gateway, container-instances, function-app, logic-app, app-service, aks.
- (Done 8 Dec in code, not applied: the foundation now defines these subnets.) Was: the foundation has no subnets for the two new modules: `AzureFirewallSubnet`, `AzureFirewallManagementSubnet` and a gateway subnet (DESIGN.md section 11, decision 3). The owner adds them before either module is tested. The five later modules need `snet-lira-aci`, `snet-lira-app` (shared with the logic app) and `snet-lira-aks` only for a private test or real use: the standalone tests of app-service, function-app, logic-app, container-instances and aks run without any subnet (public switch on, test only; DESIGN.md rule 27). The firewall and application gateway tests still need their subnets.
