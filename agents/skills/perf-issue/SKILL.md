---
name: perf-issue
description: A measured slowness to trace and improve against a baseline.
disable-model-invocation: true
---

# Perf issue

**You own the measurement story. Plan, review, verify the numbers.** Tie every fix to a measurement, don't read source instead of measuring.

1. Capture a baseline trace via the repo's `verify-<app>` skill when the repo has one (`.claude/skills/verify-<app>/`), otherwise by driving the surface directly (T3 `preview_*` tools for web, the CLI itself for CLIs). Vet the baseline, and each later number, with the **benchmark-checklist** skill.
2. `how` to ground hypotheses. Don't claim a perf ceiling without running it first.
   Try the performance mantras in order, cheapest first:
   1. Don't do it. Stop work whose result nothing uses rather than cheapening it.
   2. Do it, but don't do it again.
   3. Do it less.
   4. Do it later.
   5. Do it when they're not looking.
   6. Do it concurrently.
   7. Do it cheaper.

   When an earlier mantra meets the target, stop.
3. Plan the fix from the trace. If it crosses a function boundary, `architect` first. Delegate implementation to a subagent on the item-thread model per the Relay rule in `~/.local/share/agents/WORKFLOW.md`. Subagents are `delegate_task` children on the item-thread model and effort per the Relay rule in `~/.local/share/agents/WORKFLOW.md`. Review the diff. Capture a post-fix trace.
   Apply the **sequence-verifiable-units** principle skill, verifying each attempt before trying the next.
4. Parse and compare the artifacts (JSON to sqlite, diff). "Inconclusive" or wrong-surface is not a pass. Flag it.
5. Cite the measurement in the PR.
6. Run `describe-pr` (`~/.local/share/agents/skills/describe-pr/SKILL.md`) then `review-loop` (`~/.local/share/agents/skills/review-loop/SKILL.md`).

For sustained improvement against a metric rather than a one-off fix, use the `hillclimb` skill.

**Reply:** baseline number, post-fix number, delta, artifact path.
