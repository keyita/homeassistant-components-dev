---
id: acds.steering.docs-at-commit
kind: steering
version: 1.0.0
owner: acds
title: Docs at Commit
description: "Always-on documentation governance: a change touching documented behaviour updates the affected docs in the same commit, scoped to the diff and batched at the commit boundary; the guided regime's substitute for a planning-stage docs step; triggers on every commit; keywords: docs, documentation, commit, README, changelog, atomic, doc-sync, scope."
license: Apache-2.0
lifecycle: draft
scope: project
inclusion: always
sources:
  - ref: "owner design session 2026-09-15/16 (tiered-delivery model)"
    retrievedAt: 2026-09-16
    took: the docs-update-at-the-commit-boundary rule — batch the documentation cost into one scoped pass instead of scattering it through the session, so docs and code stay atomic
---

# Docs at Commit

**When:** before every commit. In the guided regime
(`acds.workflow.quick-fix`) this steering *is* the docs stage; in the planned
regimes a workflow docs step satisfies it and this is the backstop.

**Rule:** a change that touches documented behaviour updates the affected docs
in the same commit.

## Scope is the diff

Update only what the diff touched. Map changed paths → the documents that
describe them; a document the diff does not affect is not in scope.

- Read the staged diff (`git diff --cached --name-only`).
- For each changed path, find the docs that describe it (READMEs, guides,
  `docs/`, catalog descriptions, help text).
- Update those; leave the rest.

Batching the doc cost at the commit boundary — one scoped pass — is cheaper than
scattering incremental doc edits through the session, and it keeps docs and code
atomically consistent in one commit.

## Fail safe

If you cannot tell whether a document is affected, **ask** — never silently
skip. A missed doc update is invisible until it misleads someone; a question
costs one line.

## What counts as documented behaviour

Public interfaces, CLI verbs and flags, configuration keys, workflow steps,
agent roles, artifact schemas, and any prose that states what the system does.
Internal refactors with no behaviour change are out of scope.

## Failure modes

Committing a behaviour change with stale docs; sweeping unrelated documents into
the commit; deferring doc updates to a later commit (no longer atomic); silently
skipping when the mapping is unclear.
