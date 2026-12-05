# Status

Last updated: 6 Dec 2026. Short current state only; history is in [session-log.md](session-log.md), decisions in [DESIGN.md](../DESIGN.md).

## Who does what
- Owner: applies the bootstrap (and foundation), tests at most a few other modules, reviews every friend's PR with an AI assistant (see `AGENTS.md`, "Reviewing a friend's PR").
- Friends: deploy-test and fix all the other modules.

## Done
- 20 modules in `infra-modules/` written. `fmt` and `validate` pass. **None has been deployed.** `tflint`, `trivy` and `checkov` have not been run.
- PR #1 merged into `main`.
- GitHub: ruleset on `main` created; collaborator invites sent. Merge commits only; head branches deleted by hand.
- Azure: all 13 resource providers the modules need are registered (checked 5 Dec).
- Azure: cost alerting made by hand: `rg-lira-sub-cost-cin` and action group `ag-lira-sub-cost-cin` (email rows added), both tagged; subscription budget `budget-lira-sub-cost-cin` created and checked; recorded in DESIGN.md (6 Dec).

## Next, in order
1. Owner confirms the last friend: invite as guest, add to `Team.App.LiraSpaces.DevOps` and to the action group, enable MFA, check the GitHub invite.
2. Documentation pass asked for by the owner: READMEs, Claude and AI rule files, session docs.
3. Write the WhatsApp message to the friends covering all the GitHub and Azure setup done (not stored with personal details in this repository).
4. Friends accept the Azure and GitHub invites (five Azure invites pending at the last check).
5. Send a test notification from the action group (not confirmed as done).
6. Apply `lira-state-bootstrap` (plan shown first; the owner's IP is passed as `TF_VAR_allowed_ip_addresses`), then move its state to Azure.
7. Apply `liraspaces-foundation` for dev, which creates `rg-lira-dev-cin`.
8. Give `Team.App.LiraSpaces.DevOps` its roles on `rg-lira-dev-cin`; fill the dev ids table in `CONTRIBUTING.md`.
9. Friends deploy-test modules, one module per PR; the owner reviews each PR for departures from the design.

State bootstrap and foundation not applied (as of 5 Dec). Owner decided: bootstrap waits until invites and groups are done too (action group and budget are done).

## To confirm with the owner, then record in DESIGN.md
- Whether testers get Reader on the subscription (recommended: no).

## Open items
- No `CODEOWNERS`, PR template, Dependabot config, pre-commit or CI workflows yet (so no required status checks).
- Dependabot alerts, secret scanning and push protection: advised, not confirmed as switched on.
- Front Door Standard cannot reach internal Container Apps: design decision needed.
- Private DNS zones are not yet in the foundation.
- `app-insights` and `log-analytics` secure defaults may need local auth or public access set in the roots.
- Some module test values use real dev names: one tester at a time, destroy afterwards.
- The subscription is a trial with limited time and credit: destroy after each test. Some services may be restricted on it (Front Door possibly; not verified).
- Lira tickets: update postponed by the owner. Modules without a ticket: network-security-group, communication-services, front-door, waf-policy, load-balancer.
