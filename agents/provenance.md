# Agent resource sources

[The original collection](https://github.com/curtisjm/skills/tree/2a84999f702bf9ee85f59146610b1da456fbb3d4) supplies the local triage skill and the original shell checker. Triage can search the checkout directly when a locator is unavailable. The Python rewrite parses YAML headers, follows installed skill links and recognizes references under `~/.local/share/agents/skills`.

The [skill selections](../modules/features/agents/skills.nix) use [Matt Pocock's collection](https://github.com/mattpocock/skills/tree/5beb35b040e3de97e54fa9e386d7e42d15c295c2) directly. At import, the complete directories for codebase-design, domain-modeling, grilling and writing-for-agents matched the original collection byte for byte. Review changes to these directories when updating the `matt-skills` input.

## Workflow guides

The [workflow guide](https://github.com/curtisjm/skills/blob/2a84999f702bf9ee85f59146610b1da456fbb3d4/WORKFLOW.md), model table and worker instructions travel with the installed skills. The relay reads role assignments from the table. The how, no-comments, arena, eval, interrogate and swarm skills use the same installed tree. The examples use placeholder project names and issue identifiers.

## Subagent prompts

The locator, analyzer, pattern finder and web researcher adapt the [original agent definitions](https://github.com/curtisjm/skills/tree/2a84999f702bf9ee85f59146610b1da456fbb3d4/agents) from [HumanLayer](https://github.com/humanlayer/skills/tree/653b6411c1f70c275a18e37673b042ff99f67ceb/plugins/rpi/agents). The shorter prompts describe the evidence each role should return and allow relevant sources available to the parent.

The comment reviewer retains the [pstack prompt](https://github.com/cursor/plugins/blob/9580c23696ac8d7abed0c166f2f9918800afb819/pstack/agents/comment-sicko.md) from the original collection. Each client receives its own metadata.

## Workflow helpers

The [original scripts](https://github.com/curtisjm/skills/tree/2a84999f702bf9ee85f59146610b1da456fbb3d4/bin) supply `check-plan`, `gate` and `worktree-audit`. The gate reads the device DNS name from Tailscale. Run `gate --url FILE` to print the address or `gate FILE` to start a Plannotator review over the tailnet.

Run `worktree-audit -b origin/main` from a repository to review cleanup candidates. It fetches remote refs and searches local Claude and Codex session files for recent work. It never removes worktrees.
