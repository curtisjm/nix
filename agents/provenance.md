# Agent resource sources

[The original collection](https://github.com/curtisjm/skills/tree/2a84999f702bf9ee85f59146610b1da456fbb3d4) supplies the local triage skill and the original shell checker. Triage can search the checkout directly when a locator is unavailable. The Python rewrite parses YAML headers, follows installed skill links and recognizes references under `~/.local/share/agents/skills`.

The [skill selections](../modules/features/agents/skills.nix) use [Matt Pocock's collection](https://github.com/mattpocock/skills/tree/5beb35b040e3de97e54fa9e386d7e42d15c295c2) directly. At import, the complete directories for codebase-design, domain-modeling, grilling and writing-for-agents matched the original collection byte for byte. Review changes to these directories when updating the `matt-skills` input.

## Statechart

The [pstack statechart runner](https://github.com/cursor/plugins/tree/aaeb0ea3a0584995aa8f55ce44c6c5259414b896/pstack/skills/statechart) matched the original scripts and rendering reference at import. The local skill keeps the task working directory convention. The fleet command runs the pinned TypeScript entry point with Nix-provided Java and TLC, so running a model requires no mise setup.
