FROM node:24-bookworm-slim

ARG PI_VERSION=latest

RUN apt-get update \
    && apt-get install -y --no-install-recommends bash build-essential ca-certificates curl fd-find git jq less python3 python3-pip ripgrep tree unzip \
    && ln -s /usr/bin/fdfind /usr/local/bin/fd \
    && rm -rf /var/lib/apt/lists/*

# GitHub CLI from GitHub's apt repo (keyring via curl, not a piped installer).
RUN mkdir -p -m 755 /etc/apt/keyrings \
    && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg -o /etc/apt/keyrings/githubcli-archive-keyring.gpg \
    && chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" > /etc/apt/sources.list.d/github-cli.list \
    && apt-get update && apt-get install -y --no-install-recommends gh \
    && rm -rf /var/lib/apt/lists/*

# AWS CLI v2: current official build (Debian's apt package is 2.9.x), from the zip, not a piped script.
RUN apt-get update && apt-get install -y --no-install-recommends unzip && rm -rf /var/lib/apt/lists/* \
    && curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-$(uname -m).zip" -o /tmp/awscliv2.zip \
    && unzip -q /tmp/awscliv2.zip -d /tmp && /tmp/aws/install && rm -rf /tmp/aws /tmp/awscliv2.zip

# uv/uvx (for Python-based MCP servers) and starship (prompt), from release tarballs.
RUN set -eux; arch="$(uname -m)"; \
    curl -fsSL "https://github.com/astral-sh/uv/releases/latest/download/uv-${arch}-unknown-linux-gnu.tar.gz" | tar -xz -C /usr/local/bin --strip-components=1; \
    curl -fsSL "https://github.com/starship/starship/releases/latest/download/starship-${arch}-unknown-linux-musl.tar.gz" | tar -xz -C /usr/local/bin starship

RUN npm install -g --ignore-scripts "@earendil-works/pi-coding-agent@${PI_VERSION}"

# The sandbox filesystem is read-only outside /workspace and /tmp, and blocks
# first-use downloads. So: install settings + packages into a read-only seed at
# build time, and have the `pi` wrapper copy it into /workspace/.pi-agent (writable,
# persists across stop/start) on first run.
ENV AWS_REGION=us-east-1
ENV PI_AGENT_SEED=/usr/local/share/pi-agent-seed
COPY pi-settings.json /usr/local/share/pi-agent-seed/settings.json
COPY pi-extensions/ /usr/local/share/pi-agent-seed/extensions/
COPY mcp.json /usr/local/share/openshell-mcp/mcp.json
COPY models.json /usr/local/share/pi-agent-seed/models.json
# OpenShell Policy Advisor guide + the pointer Pi loads from its agent dir (see advisor/README.md).
COPY advisor/policy_advisor.md /usr/local/share/openshell-advisor/policy_advisor.md
COPY advisor/AGENTS.md /usr/local/share/pi-agent-seed/AGENTS.md
RUN PI_CODING_AGENT_DIR=/usr/local/share/pi-agent-seed pi install npm:pi-powerline-footer \
    && PI_CODING_AGENT_DIR=/usr/local/share/pi-agent-seed pi install npm:pi-web-access \
    && PI_CODING_AGENT_DIR=/usr/local/share/pi-agent-seed pi install npm:pi-subagents \
    && PI_CODING_AGENT_DIR=/usr/local/share/pi-agent-seed pi install npm:pi-mcp-adapter \
    && chmod -R a+rX /usr/local/share/pi-agent-seed /usr/local/share/openshell-advisor /usr/local/share/openshell-mcp

RUN mv /usr/local/bin/pi /usr/local/bin/pi-real
COPY pi-wrapper.sh /usr/local/bin/pi
RUN chmod 755 /usr/local/bin/pi

RUN mkdir -p /workspace && chown node:node /workspace
USER node
WORKDIR /workspace
ENV PI_CODING_AGENT_DIR=/workspace/.pi-agent
