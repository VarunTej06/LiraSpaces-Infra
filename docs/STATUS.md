# Status

Last updated: 5 Dec 2026. Short current state only; history is in [session-log.md](session-log.md), decisions in [DESIGN.md](../DESIGN.md).

## Who does what
- Owner: applies the bootstrap (and foundation), tests at most a few other modules, reviews every friend's PR with an AI assistant (see `AGENTS.md`, "Reviewing a friend's PR").
- Friends: deploy-test and fix all the other modules.

## Done
- 20 modules in `infra-modules/` written. `fmt` and `validate` pass. **None has been deployed.** `tflint`, `trivy` and `checkov` have not been run.
- PR #1 merged into `main`.
- GitHub: ruleset on `main` created; collaborator invites sent. Merge commits only; head branches deleted by hand.
- Azure: all 13 resource providers the modules need are registered (checked 5 Dec).
- Azure: resource group `rg-lira-sub-cost-cin` created by hand, for cost alerting.

## Next, in order
1. Owner collects friends' email addresses (never written into this repository).
2. Invite friends as guests; create Entra ID security group(s) for testers.
3. Create the cost action group (one email row per person) and the subscription budget.
4. Apply `lira-state-bootstrap` (plan shown first; the owner's IP is passed as `TF_VAR_allowed_ip_addresses`), then move its state to Azure.
5. Apply `liraspaces-foundation` for dev, which creates `rg-lira-dev-cin`.
6. Give the tester group(s) their roles on `rg-lira-dev-cin`; fill the dev ids table in `CONTRIBUTING.md`.
7. Friends deploy-test modules, one module per PR; the owner reviews each PR for departures from the design.

Checked 5 Dec: no action group and no budget existed yet; state bootstrap and foundation not applied.

## To confirm with the owner, then record in DESIGN.md
- Tester groups (suggested `grp-lira-tf-testers-dev`, `grp-lira-tf-rbac-dev`) and whether they get Reader on the subscription (today DESIGN.md says Contributor on `rg-lira-dev-cin` only).
- The hand-made cost resource group and the action group name.

## Open items
- No `CODEOWNERS`, PR template, Dependabot config, pre-commit or CI workflows yet (so no required status checks).
- Dependabot alerts, secret scanning and push protection: advised, not confirmed as switched on.
- Front Door Standard cannot reach internal Container Apps: design decision needed.
- Private DNS zones are not yet in the foundation.
- `app-insights` and `log-analytics` secure defaults may need local auth or public access set in the roots.
- Some module test values use real dev names: one tester at a time, destroy afterwards.
- The subscription is a trial with limited time and credit: destroy after each test. Some services may be restricted on it (Front Door possibly; not verified).
- Lira tickets: update postponed by the owner. Modules without a ticket: network-security-group, communication-services, front-door, waf-policy, load-balancer.
- After the setup: update module and root READMEs as needed, and write the friends' message about the GitHub and Azure setup.
