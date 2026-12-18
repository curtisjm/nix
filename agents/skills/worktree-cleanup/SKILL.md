---
name: worktree-cleanup
description: 'Reclaiming local disk by pruning merged or abandoned git worktrees and stale iOS simulators ("what''s using my disk", "clean up worktrees", "prune safe-to-prune worktrees", "free up space", "delete old simulators").'
disable-model-invocation: true
---

# Worktree and simulator cleanup

1. Snapshot and audit. Record `df -h /`, then run `~/.local/share/agents/bin/worktree-audit [-b <pr-base-ref>] [repo-path]` (principle-build-the-lever). Without `-b` it checks `MERGED` against `origin/HEAD`, so pass `-b origin/<branch>` when PRs target another branch. It reads paths from `git worktree list`, never hand-typed, since a hand-typed `myrepo-worktrees/x` misses one that lives at `{TASKDIR}/repos/myrepo-x` (principle-encode-lessons-in-structure). It classifies each worktree by size, age, merge state, uncommitted work, PR state, and the newest chat that touched it, then suggests a bucket. The transcript scan is slow, so background it.
2. The bucket is advice, not permission. The active T3 threads (`t3_thread_list`, including settled=false) and their bound worktrees are the real artifact (principle-prove-it-works). Get that set from the user or `t3_thread_list` and cross-check every candidate. The lever has marked `safe` a worktree the user had pinned, so the active set wins.
3. Verify usage before deleting. Check the owning thread and any children that may still use the checkout. Only inspect transcripts identified with this worktree and run. If ownership remains unclear, leave the tree alone.
4. Preserve uncommitted work. Treat `wip:N`, `untracked:N`, unknown status and active worktrees as holds. Report the affected paths. A closed PR alone does not prove a merge. Verify the branch and base before removing any clean, inactive worktree.
5. Use `git worktree remove <path>` on each confirmed candidate. If Git refuses, report why and keep the checkout. Confirm the result with `df -h /` and a fresh worktree list.
6. Simulators and other reclaimers. Simulators are usually the next-biggest win. `xcrun simctl --set testing delete all` (XCTestDevices clones), `xcrun simctl delete unavailable`, and `xcrun simctl runtime list` then `runtime delete <id>` for old runtimes. More when needed: package caches (pnpm, uv, brew, yarn). Clear only caches the user has not said to keep.

This is the one playbook that deletes user state with no code review to catch a slip, so the gates above are the review.

**Reply:** `df -h /` before and after with space reclaimed, the worktrees pruned, and a one-line reason for each held back (in-use by which chat, or uncommitted work).
