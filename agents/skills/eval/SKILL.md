---
name: eval
description: "Testing how a skill, structure, or prompt change affects agent behavior before promoting it."
disable-model-invocation: true
---

# Eval

**You own the experiment design. Plan, blind, run, synthesize.** Use it when a PR to `curtisjm/skills` changes what an agent does rather than how a file is wired.

**Non-negotiables for blinding:**

- No `eval`, `test`, `judge`, `experiment`, `rubric`, `score`, `compare`, `benchmark`, `candidate`, or `arena` in any directory, file, or prompt the candidate sees.
- The candidate prompt looks like an organic user request. State the goal, not the meta.
- No chain-eliciting cues. Don't ask the candidate to list which skills, principles, or files they applied. Ask for design notes generally and grade chain-following from code shape, not self-report.
- Sanitize directory and slug names. Use project-shaped names a user might pick.
- Don't tell the candidate other candidates exist.
- The judge can know it's judging but sees outputs by sanitized label only, never by model name.
- Comparing two variants: one judge scores both sets in a single pass on one scale, blind to which set each came from.

**Steps:**

1. **Frame.** State what variant is under test and what behavior counts as success. Write the rubric (3-6 concrete criteria) for the judge only. Hold it back from candidates.
2. **Set up sanitized environments.** Give each candidate an isolated workspace and skill search path. Before launch, verify the harness resolves the intended skill to that variant’s exact contents. Exclude competing installed copies without modifying the user’s profile. If isolation cannot be verified, mark the run blocked. Plant any context an organic task would have: a project skeleton, the skills the candidate would naturally read.
3. **Author one organic prompt.** What a user would type. No leakage of what's being measured.
4. **Spawn N parallel candidates** as `delegate_task` children following the **arena** launch procedure. For comparisons, run each variant on the same models with matching effort and repetition counts. Compare only matched runs and report missing pairs. Each works in its own sanitized worktree under `{TASKDIR}/repos/`. Same prompt to each. Subagents are `delegate_task` children on the item-thread model and effort per the Relay rule in `~/.local/share/agents/WORKFLOW.md`.
5. **Spawn one blinded judge** on a different model family per the **arena** skill's Phase C. Judge sees outputs by sanitized label and the rubric, never a model name.
6. **Verify the chain from evidence.** Use the candidate’s child thread and run ID to read its tool trace through the orchestrator. If the provider exposes a matching native session ID, you can instead open that exact session in the candidate’s Claude project directory or Codex session store. Confirm the workspace matches the isolated candidate directory. Never treat a T3 thread ID as a native session ID. Never scan unrelated Claude or Codex chats. If the session cannot be identified, mark the chain unverified. Exclude runs that loaded a different copy or lack evidence of which variant ran. Grade the files actually opened and the resulting code.
7. **Read every candidate output yourself** end to end. Compare to the judge's verdict. Disagreement means a model is biased or the rubric is ambiguous. Synthesize.

**Reply:** variant under test, rubric, per-candidate notes, judge's verdict, your synthesis, and a recommendation for whether to promote the variant.
