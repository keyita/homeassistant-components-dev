---
always: true
---

# Git Hygiene

**When:** before every git write — commit, branch, tag. Read-only git never
triggers this steering.

**Rule:** every commit is one reviewable change with a message a stranger can
understand six months later, and history stays bisectable.

## Commit template

Every commit message follows this template:

```text
<type>(<scope>): <imperative subject>

[optional body]

[optional footer(s)]
```

- **type** — one of `feat`, `fix`, `docs`, `refactor`, `test`, `chore`,
  `perf`, `build`, `ci`. If none fits, `chore` is the default.
- **scope** — the area of the codebase the change touches (`engine`,
  `catalog`, `conformance`, `portal`, `plane`). Omit when the repo has
  a single area or the change is repo-wide; be consistent with what the
  repo's history already uses.

## Subject line

- Imperative mood: "add", not "added" or "adds" — the subject completes
  *"this commit will …"*.
- Subject ≤ 50 chars where possible, never over 72.
- No trailing period.
- Lowercase after the type prefix, matching the house style of this catalog's
  consumers (`feat(catalog): …`, `fix(engine): …`).

## Body

- Separated from the subject by a blank line.
- Wrapped at 72 chars.
- Answers *why* — the forces, the rejected alternative, the link to the
  decision. What the diff shows is already known; the body adds what it
  cannot.

## Atomicity

- One logical change per commit; if the description needs "and", split the
  commit.
- Anything that makes a future `git bisect` land on a working tree that does
  not build or pass tests belongs in the same commit as the change it
  supports, not a follow-up.
- Generated files, build output, and secrets never enter history — the
  miss is unfixable without rewriting.

## Branches and tags

- Branch names state intent: `feat/<short-name>`,
  `fix/<short-name>`, `docs/<short-name>`.
  The prefix matches the commit type vocabulary.
- Tags mark release boundaries only (semver), never individual changes.
- A branch whose tip is merged into the default branch is deleted as part
  of landing the merge — local and, where it existed, on the remote — not
  left for a later cleanup pass. Deleting a merged branch is safe by
  construction: `git branch -d` refuses anything unmerged, so prefer it
  over `-D` and let an unmerged tip stop the deletion. Each session leaves
  the repo at the default branch plus nothing.

## Fail safe

If you cannot state the change in one imperative subject, the commit is not
one change — split it. If you must commit something that breaks the build,
flag it in the body ("follow-up: X lands in <next>") so bisect users are
warned.

## Failure modes

Committing multiple logical changes as one; subject in past tense or third
person; a body that paraphrases the diff instead of explaining why; orphaned
`fixup`-style commits in a shared branch; tagging a moving target; pushing
generated files or secrets; merged branches left behind after their work
landed.
