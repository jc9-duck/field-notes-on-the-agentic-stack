#!/usr/bin/env bash
# Show which real back-end model served each request, from Pi's session logs.
# Usage: ./usage.sh [N]   (last N requests, default 20; "all" for everything)
# Reads /workspace/.pi/sessions/*.jsonl inside the sandbox; works for every provider.
set -euo pipefail
NAME="${PI_SANDBOX:-pi-os}"
N="${1:-20}"

rows=$(openshell sandbox exec -n "$NAME" -- bash -c '
  cat /workspace/.pi/sessions/*.jsonl 2>/dev/null |
  jq -r "select(.type==\"message\" and .message.role==\"assistant\" and .message.usage != null)
    | [.timestamp, .message.provider, .message.model, (.message.thinkingLevel // \"-\"),
       (.message.usage.input + .message.usage.cacheRead + .message.usage.cacheWrite),
       .message.usage.output, (.message.durationMs // 0), (.message.usage.cost.total // 0), (.message.stopReason // \"-\")] | @tsv" |
  sort')

[ -n "$rows" ] || { echo "no usage found in sandbox $NAME"; exit 0; }

shown="$rows"; [ "$N" = all ] || shown=$(printf '%s\n' "$rows" | tail -n "$N")

echo "== last requests =="
printf '%s\n' "$shown" | awk -F'\t' 'BEGIN{printf "%-19s %-15s %-48s %-6s %8s %7s %6s %9s %s\n","time(UTC)","provider","model","think","in","out","sec","cost$","result"}
  {printf "%-19s %-15s %-48s %-6s %8d %7d %6.1f %9.4f %s\n", substr($1,1,19), $2, substr($3,1,48), $4, $5, $6, $7/1000, $8, ($9=="stop"||$9=="toolUse"||$9=="end_turn")?"ok":$9}'

echo
echo "== totals by provider/model (all sessions; 'err' = failed requests) =="
printf '%-70s %5s %4s %10s %8s %9s\n' "provider / model" reqs err in out 'cost$'
printf '%s\n' "$rows" | awk -F'\t' '{k=$2" / "$3; n[k]++; if($9=="error")e[k]++; i[k]+=$5; o[k]+=$6; c[k]+=$8; tn++; tc+=$8}
  END{for(k in n) printf "%-70s %5d %4d %10d %8d %9.4f\n", substr(k,1,70), n[k], e[k], i[k], o[k], c[k];
      printf "%-70s %5d %35.4f\n","TOTAL",tn,tc}' | sort -k1,1 | awk '/^TOTAL/{t=$0;next}{print}END{print t}'
