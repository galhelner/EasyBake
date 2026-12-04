---
name: commit
description: Guides creating clean, atomic git commits grouped by logical change whenever the user asks to commit changes.
---

# Atomic Commit Workflow

Whenever the user asks to commit changes (e.g., "commit", "commit this", "commit my changes"), follow this procedure to split work into clean, logical commits.

## 1. Inspect All Changes First
1. Run `git status` to list all modified, untracked, and staged files.
2. Run `git diff` (and `git diff --cached` if anything is already staged) to understand the exact changes in each file.

## 2. Group Changes by Logical Concern
Decide how many commits are needed by grouping changes by **what they accomplish**, not just by file type:
- **Separate unrelated work into separate commits**. For example:
  - A UI fix or feature (including its closely related widgets, state wiring, and localization `.arb`/generated files) -> 1 commit.
  - Updates to agent rules, skills, or documentation (`AGENTS.md`, `.agents/skills/**`) -> separate commit.
  - Independent backend service changes (`services/recipe-service`, `services/chat-service`, `services/ai-service`) or unrelated bug fixes -> separate commits per logical change.
- If a file was already staged alongside unrelated changes, unstage first (`git reset`) before creating each grouped commit.

## 3. Stage & Commit Each Group
- **Windows Execution Rule**: Always run `git add`, `git commit`, and `git reset` with `BypassSandbox: true` on the first attempt, and run each command separately (do not chain with `;` or `&&`).
- For each logical group:
  1. Stage only the files for that group:
     `git add <path1> <path2> ...`
  2. Commit with a clear, concise Conventional Commit message (`feat`, `fix`, `refactor`, `chore`, `docs`, `ci`) that describes the specific change:
     `git commit -m "<type>(<scope>): <concise summary>"`
- Do **not** run `git push` unless the user explicitly asks to push.

## 4. Verify & Report
- Run `git status` (and optionally `git log -n <count> --oneline`) to confirm the commits were created cleanly and report each commit hash/message and its included files to the user.
