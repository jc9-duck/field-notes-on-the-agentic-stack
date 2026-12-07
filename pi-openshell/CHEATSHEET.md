# OpenShell cheat sheet

Sandbox name used below: `pi-os`. Replace as needed.

## Sandboxes
```
openshell sandbox list                 # all sandboxes: name, created, phase (Ready / Error)
openshell sandbox get pi-os            # details for one
openshell sandbox get pi-os --policy-only   # effective policy only
openshell sandbox stop pi-os
openshell sandbox start pi-os          # recover from Error after Ctrl+C on create
openshell sandbox delete pi-os         # destroys /workspace too
openshell sandbox exec --tty pi-os -- bash   # shell inside (use instead of `connect`)
openshell sandbox exec pi-os -- ls -la /workspace   # one-off command
```

## Policy
```
openshell policy get pi-os --full
openshell policy lint policy.yaml
openshell policy set pi-os --policy policy.yaml
```

## Policy Advisor (drafts)
```
openshell rule get pi-os --status pending   # blocked-connection drafts
openshell rule approve pi-os --chunk-id <id>
openshell rule reject pi-os --chunk-id <id> --reason "..."
openshell rule history pi-os
openshell term                              # terminal UI
openshell settings get pi-os                # agent_policy_proposals_enabled, proposal_approval_mode
```

## Logs / usage
```
openshell logs pi-os --source sandbox
./pi.sh usage                               # recent Pi requests, models, cost
```

## Remove an approved rule
There is no `rule delete`. Use `policy update`:
```
openshell policy update pi-os --remove-rule <rule_name> --dry-run   # preview
openshell policy update pi-os --remove-rule <rule_name> --wait
openshell policy get pi-os --full | grep -i <host>                  # should print nothing
```

## Mac DNS
```
scutil --dns                          # what macOS really uses (not /etc/resolv.conf)
networksetup -getdnsservers Wi-Fi
networksetup -setdnsservers Wi-Fi empty   # back to DHCP/router DNS
sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder
```

## DNS filtering for the sandbox (Cloudflare 1.1.1.3, malware + adult)
Lesson learned: setting the Mac's DNS did NOT reach the sandbox, and
`colima start --dns` did not either. What worked is the Docker daemon setting.

Order of events for an outbound request:
1. Pi asks the sandbox stub (127.0.0.53) and gets a synthetic 198.18.x.x address.
2. OpenShell proxy checks the allowlist (binary + host:port). No rule = denied here,
   no real DNS lookup happens (`policy_dns_ineligible`, curl exit 7).
3. Only if a rule matches, the proxy resolves the real name. Via Docker's resolvers.
4. A filtered answer (0.0.0.0 / ::) = `policy_dns_no_valid_address`, curl exit 6.

So the filter only guards hosts you have already approved. Reviewing drafts is still the first gate.

Config in `/Volumes/T7/Colima/default/colima.yaml` (COLIMA_HOME=/Volumes/T7/Colima):
```
docker:
  dns:
    - 1.1.1.3
    - 1.0.0.3
```
Apply: `colima stop && colima start`, then `openshell sandbox stop pi-os && openshell sandbox start pi-os`
(the Colima restart leaves the sandbox in Error).

Checks:
```
docker run --rm busybox cat /etc/resolv.conf              # should show 1.1.1.3
docker run --rm busybox nslookup pornhub.com              # blocked answer (:: or 0.0.0.0)
colima ssh -- getent hosts pornhub.com                    # still real: VM gateway 192.168.5.1 is unfiltered, expected
```
End-to-end test (pornhub.com is a standard filter test; headers only):
1. Approve the pending draft: `openshell rule approve pi-os --chunk-id <id>`
2. In Pi: `curl -sS -I --max-time 20 http://pornhub.com` -> `Could not resolve host` (exit 6)
3. `openshell logs pi-os --source sandbox -n 60 | grep -i pornhub` -> `policy_dns_no_valid_address`
4. Remove the rule (see "Remove an approved rule") and reject leftover drafts.

Gotchas:
- "Gateway" is two things: the OpenShell gateway (launchd, :17670) and the Colima/Lima
  VM gateway (192.168.5.1, DNS inside the VM). Unrelated.
- Mac `dscacheutil`/`getaddrinfo` returned a real A record for blocked names while `dig @1.1.1.3`
  returned 0.0.0.0. Do not test the filter with the Mac system resolver; use `dig @1.1.1.3`.
- Colima stop/start kills sandbox main processes: `openshell sandbox stop` then `start`.
- Reputation only blocks known-bad names. It is not a substitute for reviewing drafts.
