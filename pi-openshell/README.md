# pi-openshell

Pi running in an OpenShell sandbox, with OpenRouter, NVIDIA NIM and Amazon Bedrock
as providers. Switch between them with `/model` inside Pi.

Based on `../sandbox/model-router/` minus Switchyard and MCP (later phases).

## Setup (once)

    ./pi.sh build
    ./pi.sh profiles

Create each provider with its key in your shell (hidden prompt, nothing written to disk):

    read -rs OPENROUTER_API_KEY && export OPENROUTER_API_KEY
    openshell provider create --name openrouter --type openrouter --from-existing

    read -rs NVIDIA_API_KEY && export NVIDIA_API_KEY
    openshell provider create --name nvidia --type nvidia --from-existing

    read -rs AWS_BEARER_TOKEN_BEDROCK && export AWS_BEARER_TOKEN_BEDROCK
    openshell provider create --name bedrock --type bedrock --from-existing

## Daily use

    ./pi.sh up       # create, or restart if it exists
    ./pi.sh pi       # runs Pi in the sandbox with a forced TTY; /quit leaves it running
    ./pi.sh pi -c    # extra args pass through to pi
    ./pi.sh stop

## Gotchas learned

- `./pi.sh shell` (`sandbox connect`) can sit at a blank screen; `exec --tty -- pi` works, so use `./pi.sh pi`.
- Always `stop` before `start`; `start` on a live sandbox kills it. `./pi.sh up` does this.
- The sandbox main process must stay alive (`sleep infinity`). If it exits the
  sandbox goes `Completed` and `start` hangs.
- Image `ENV` is not inherited by `exec`/`connect` sessions; `pi-wrapper.sh` sets defaults.
- Outside `/workspace` and `/tmp` the sandbox is read-only, and `/opt` isn't readable.
  Pi's agent dir lives in `/workspace/.pi-agent`, seeded from `/usr/local/share`.
- Gateway config (Colima on T7) is in `/opt/homebrew/var/openshell/gateway.toml`.
- Bedrock: the proxy rejects HTTP/2, so the wrapper sets `AWS_BEDROCK_FORCE_HTTP1=1`.
  Claude models need regional inference-profile IDs (`us.anthropic.…`), not bare `anthropic.…`.
- Pi auto-discovers extensions only as `*.ts`/`*.js` (not `.mjs`) in the agent dir's `extensions/`.
- `/workspace/.pi-agent` is seeded once. After rebuilding the image, an existing sandbox keeps
  its old extensions/settings; use `./pi.sh down && ./pi.sh up` (or copy files in) to pick up changes.
- `--model router/auto` fuzzy-matches OpenRouter's own paid `openrouter/auto`. Select the virtual
  model with `--provider router --model auto:low|high`, or pick it in `/model`.
