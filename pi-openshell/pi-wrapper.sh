#!/bin/sh
# Sessions started via `sandbox exec`/`connect` don't inherit the image's ENV,
# so every variable this needs gets a default here.
export PI_CODING_AGENT_DIR="${PI_CODING_AGENT_DIR:-/workspace/.pi-agent}"
export AWS_REGION="${AWS_REGION:-us-east-1}"
# OpenShell's proxy rejects HTTP/2; this makes the Bedrock SDK use HTTP/1.1.
export AWS_BEDROCK_FORCE_HTTP1="${AWS_BEDROCK_FORCE_HTTP1:-1}"
SEED="${PI_AGENT_SEED:-/usr/local/share/pi-agent-seed}"
# Seed the writable agent dir from the baked, read-only copy on first run.
if [ ! -d "$PI_CODING_AGENT_DIR" ]; then
  mkdir -p "$PI_CODING_AGENT_DIR"
  cp -R "$SEED"/. "$PI_CODING_AGENT_DIR"/
fi
# Standard (global) MCP config, seeded once. Kept out of the agent dir: Pi's own loader
# rejects `auth: "bearer"` there, and a project-level .mcp.json needs a trust prompt.
MCP_GLOBAL="${HOME:-/workspace}/.config/mcp/mcp.json"
if [ ! -f "$MCP_GLOBAL" ] && [ -f /usr/local/share/openshell-mcp/mcp.json ]; then
  mkdir -p "$(dirname "$MCP_GLOBAL")"
  cp /usr/local/share/openshell-mcp/mcp.json "$MCP_GLOBAL"
fi
exec /usr/local/bin/pi-real "$@"
