# Agent integrations

The [catalog](../modules/features/agents/mcp) defines the Model Context Protocol servers that each machine can select.

| Group | Servers | Machines |
| --- | --- | --- |
| Shared | Linear | All four |
| Work | Asana, Attio, Granola, PostHog, Slack | Both laptops and office-server |
| Personal | Convex, Vercel | Both laptops and home-server |

Each host selects groups through `fleet.agents.mcp.groups`. The shared group applies by default. Individual exclusions override both group selections and individual additions.

## Client support

- Claude Code uses [Slack's published registration](https://docs.slack.dev/ai/slack-mcp-server/connect-to-claude/). The other clients omit Slack because [Slack requires a separate app registration](https://docs.slack.dev/ai/slack-mcp-server/connect-to-harnesses/).
- Claude Code, Codex and Grok register Vercel. [Vercel's supported clients](https://vercel.com/docs/agent-resources/vercel-mcp) omit Antigravity CLI.
- Convex runs the project's installed CLI through `npx --no-install`. The project must provide Convex before the server can start.

## Account settings

Grok reads the selected servers from `~/.grok/config.toml`. The fleet disables [Claude and Cursor MCP imports](https://docs.grok.com/build/features/mcp-servers) while retaining Claude skill discovery. In `grok inspect --json`, an imported server marked `disabled` is inactive. Native registrations can omit `compatibilityStatus`.

Codex disables apps in its user settings and system requirements. Claude Code disables web connectors and plugin sync. These settings cover the managed clients. The generated file checks cannot confirm the tools a signed-in session receives from its host.

## Connect Claude Code

Each machine runs its own CLIProxyAPI service on `127.0.0.1:8317`. Claude Code reads the local endpoint and key helper from its settings. Other clients keep their own provider settings.

After the first service start, run `cliproxyapi -config "$HOME/.local/state/cliproxyapi/config.yaml" -claude-login` separately on each machine. Add `-no-browser` for a remote session. The service keeps the local key in `~/.local/state/cliproxyapi/config.yaml` and account state in the adjacent `auth` directory. Restarting the service rewrites the endpoint settings and preserves both the key and the account state. Keep this directory private.

On Linux, check `systemctl --user status cliproxyapi`. On the MacBook, check `launchctl list | grep cliproxyapi` after signing in to macOS. If the helper reports a missing key, check the service before starting a new Claude Code session.

## Run a review

Run `roborev review --wait HEAD` for a single review in any repository. The fleet default is Codex. A repository can choose a different reviewer with `review_agent` in `.roborev.toml`.

To start automatic reviews in a clone, run `roborev-enroll` there. After the next eligible commit, run `roborev-enroll --verify`. The command checks that Roborev queued exactly one automatic review for the current commit and reports its reviewer.

Enrollment stops if Git uses a custom hooks directory or an existing hook would conflict. If your hook manager supports repository-specific commands, add `roborev post-commit` once to this repository's post-commit hook. Check the job with `roborev job list`. The enrollment verifier expects the hook that Roborev installs itself.

## Check a server

Both servers start T3 Code and Roborev as user services at boot. Run `systemctl --user status t3code roborev` as Curtis to inspect them. Roborev stays on loopback. The firewall allows remote T3 Code connections only over Tailscale on TCP 3773.

In a private SSH session on the server, run `t3 auth pairing create --base-url "http://$(hostname -s):3773"`. Use the link in T3 Code on a device connected to the same tailnet. The link expires after five minutes. Use the server’s Tailscale IPv4 address if its hostname does not resolve through MagicDNS.

T3 Code includes OpenCode as an optional provider. The fleet configures no MCP servers for OpenCode.

## Update the tools

The flake lockfile pins Claude Code, Codex, Antigravity CLI, Grok and T3 Code through Numtide. The [local packages](../packages) pin Roborev, Vercel and Playwright separately. When updating one of those packages, change its version and source hashes together. The package build checks the installed version.

The MacBook and office-server include the AWS CLI and Session Manager plugin. The MacBook also includes the Vercel and Playwright CLIs.

## Change a shared skill

Add a directory under `agents/skills` with a matching name in `SKILL.md`. Keep its references and templates beside it. For an unmodified upstream skill, add the directory name to the [explicit selections](../modules/features/agents/skills.nix) and record its [source](../agents/provenance.md). Missing directories and duplicate names fail evaluation.

Home Manager installs the resource tree at `~/.local/share/agents`. Claude Code and Grok share the Claude skill directory. Codex and Antigravity use their own discovery paths. Home Manager owns individual entries and leaves unrelated entries alone. Inspect conflicting files before moving them aside.

Changing Git branches leaves active skills unchanged. Activate the new system generation to use the edited skills. Rolling the system back restores the previous collection.

## Change a subagent

Edit the shared prompt under [agents/definitions](../agents/definitions). The directory name identifies the role. Its `default.nix` supplies the description and selects the clients. An empty client attribute set uses that client's defaults. Omit the client to skip it.

Claude Code reads Markdown and Codex reads TOML. The [renderer](../modules/features/agents/definitions.nix) leaves tool permissions and MCP registrations with the parent session. A researcher can use Linear when the parent offers it. The definition grants no access on its own.

The research prompts ask agents to work read-only. The parent session enforces permissions. For a hard restriction, start the parent with the required sandbox and tool permissions.

## Change global instructions

Edit [shared.md](../agents/instructions/shared.md) for guidance that applies to every client. To add a rule for one client, put it in the same directory under `claude.md`, `codex.md`, `antigravity.md` or `grok.md`. The client receives the shared text followed by its own file. Keep project commands in the repository that runs them.

Home Manager owns `~/.grok/AGENTS.md` and `~/.grok/config.toml`. Grok’s Claude instruction import is disabled so the shared text appears once. Before activation, check for existing files at these paths. If Home Manager reports a conflict, preserve your copy and reconcile its settings before retrying. Keep credentials and local account data outside this repository.
