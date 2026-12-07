# advisor/

OpenShell's Policy Advisor guide for the agent, shipped in the image because OpenShell
0.1.10 and 0.1.11 did not install it into the sandbox on the Docker driver
(`/etc/openshell/skills` and `/AGENTS.md` were absent).

- `policy_advisor.md` is an unmodified copy of
  `crates/openshell-supervisor-process/src/skills/policy_advisor.md` at tag **v0.1.11**
  of https://github.com/ai-openshell/openshell. Refresh it when you upgrade OpenShell.
- `AGENTS.md` is our own pointer, seeded into Pi's agent dir (`/workspace/.pi-agent`),
  which Pi loads for every working directory. It points at the guide's path in the image.

The guide only matters when `agent_policy_proposals_enabled` is true (the `policy.local`
API returns `feature_disabled` otherwise). Proposals still wait for human approval;
leave `proposal_approval_mode` unset (manual).
