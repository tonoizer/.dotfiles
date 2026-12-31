---
name: create-pr
description: Verify, commit, push, and open a ready-for-review pull request on a conventional branch. Use when asked for /create-pr, open a PR, create a pull request, finish implementation, commit and push, prepare PR text, or turn local commits into a GitHub PR.
---

# Create PR

Finish the slice, then open a reviewable PR with proof.

## Workflow

1. Read `AGENTS.md`. Run `git status --short --branch` and review the diff. Confirm only intended files changed.
2. Keep related work on a dedicated branch. Never open a PR from the default branch.
3. Use a Conventional Commit-style branch name that matches the primary change: `fix/`, `feat/`, `docs/`, `refactor/`, `test/`, `perf/`, `build/`, `ci/`, or `chore/` plus a short kebab topic. Honor a repository branch convention from `AGENTS.md` when one exists.
4. If the current name is the default branch, a session branch, `tmp`, `wip`, or otherwise unsuitable, rename it before commit, push, or PR create:

```bash
git branch -m <prefix>/<short-kebab-topic>
```

If that old name was already pushed and no PR exists yet, push the renamed branch and delete the old remote ref. Do not rename a shared branch that already has an open PR without confirming the impact.
5. Run the verification required by the repository.
6. Stage explicit paths only. Commit with a Conventional Commit message when commits are needed. Do not commit secrets, unrelated files, generated noise, or unresolved conflict markers.
7. Push the current branch.
8. Create the PR with `gh`. Use a Conventional Commit-style title, a short summary, testing notes, risks, and a linked issue when one exists. Open a ready-for-review PR. Do not pass `--draft`. If the PR is still a draft after create, run `gh pr ready`.
9. Assign the operator in the same create step. Resolve the login from `gh` or git; never hardcode a username. Accept only a real GitHub login matching `^[A-Za-z0-9-]+$`. Skip bot identities such as logins ending in `[bot]`, `cursor`, or `cursoragent`. Prefer `gh api user --jq .login`, then GraphQL `viewer.login`, then the repository owner when that owner is a user. If the PR already exists without an assignee, run `gh pr edit --add-assignee "$LOGIN"`.
10. Read the initial PR checks and report their current state.

Stop before pushing if the worktree contains unrelated changes or secrets.
