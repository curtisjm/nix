---
name: close-task
description: Only use when the user explicitly invokes this skill by name.
---

# Close task

Last step of the Standard and Long paths (`~/.local/share/agents/WORKFLOW.md`). The user invokes it after the work is merged, promoted through staging and production where the plan says so, and validated at each step. It writes the retro, closes the Linear project, removes the task's worktrees, and commits the task directory to the tasks repo. Quick has no close; the merge is the close.

Runs in the task project; `{TASKDIR}` is the working directory.

## Steps

1. **Read** `{TASKDIR}/task.md` (set `phase: close`), `plan.md`, `plan-changelog.md`, every `reports/*.md`, and `decisions.tsv` when present FULLY.

2. **Confirm with the user** in one message anything the records leave open: PRs not reported merged, rollout items without a validation note, manual verification still owed. Continue only when they say it is all done.

3. **Write `{TASKDIR}/retro.md`** from `{SKILLBASE}/references/retro_template.md`: what shipped (PRs as links, `[repo#n](url)`; promotions), how the plan changed and why (from the changelog), what the reports and `decisions.tsv` flagged for the future, and what to change in the workflow or skills next time. The retro is written through the `unslop` skill.

4. **Linear**: mirror `retro.md` to the project (titled `retro.md`); set every remaining issue and sub-issue to Done; project → Done.

5. **Clean up worktrees**: for each checkout under `{TASKDIR}/repos/`, `git -C ~/dev/valency/{REPOBASENAME} worktree remove <path>`. Branches are left alone; they are merged.

6. **Commit the task record**: `~/dev/valency/tasks` is a git repo (`repos/` and `html/` are ignored). `git -C ~/dev/valency/tasks add {TASKSLUG} && git -C ~/dev/valency/tasks commit -m "Close {TASKSLUG}" && git -C ~/dev/valency/tasks push`.

7. **Respond** with exactly:

```markdown
### Done

Task `{TASKSLUG}` is closed.

- Retro: `{TASKDIR}/retro.md` · [retro.md]({url of the Linear document})
- Linear: [{linear_project}]({project URL}) → Done
```
