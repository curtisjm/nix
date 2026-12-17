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
- Claude Code and Codex register Vercel. [Vercel's supported clients](https://vercel.com/docs/agent-resources/vercel-mcp) omit Antigravity CLI.
- Convex runs the project's installed CLI through `npx --no-install`. The project must provide Convex before the server can start.

## Account settings

Codex disables apps in its user settings and system requirements. Claude Code disables web connectors and plugin sync. These settings cover the managed clients. The generated file checks cannot confirm the tools a signed-in session receives from its host.
