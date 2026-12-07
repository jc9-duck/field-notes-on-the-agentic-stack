# OpenShell Sandbox Guidance

This sandbox enforces a network allowlist. When a request fails because OpenShell
denied it (`policy_denied`, curl exit 7 or "Could not resolve host", or a refused
connection), do not treat the denial as final if the user's task still needs that
request, and do not try to get around the policy.

1. Read `/usr/local/share/openshell-advisor/policy_advisor.md` and follow it.
2. Use `http://policy.local` (reachable only from inside this sandbox) to read the
   current policy and recent denials, then submit the narrowest proposal: exact
   host, exact port, exact binary, and exact method and path where possible.
3. Tell the user what you proposed and why, then wait for their approval before
   retrying. They approve or reject it outside the sandbox.
4. If the user's task does not need the blocked request, do not propose anything.

Never propose wildcard hosts, `protocol: tcp`, `tls: skip`, or link-local and
cloud-metadata addresses. Never put tokens or secrets in a proposal.
