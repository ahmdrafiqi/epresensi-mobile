---
name: code-review-debugging
description: "Use when reviewing Flutter changes or debugging e-Presensi issues across UI, routing, models, HTTP services, authentication, secure storage, and role-based dashboards."
---

# Code review and debugging

## When to use

- Reviewing a diff for correctness, regressions, privacy, or maintainability.
- Tracing a runtime, API, authentication, routing, or widget failure.
- Preparing a concise diagnosis with evidence and verification results.

## Procedure

1. Read the relevant source, tests, and current diff before proposing a cause or edit. Preserve unrelated worktree changes.
2. Trace the failing path from UI/route to service/model/storage and back; confirm the actual HTTP verb, URL, headers, payload, response, and status before diagnosing an API issue.
3. Compare behavior with existing tests and the backend contract. The Laravel server is maintained separately; ask its owner for logs/contracts when client evidence is insufficient.
4. Rank findings by user impact and confidence. Distinguish confirmed defects from hypotheses and report exact evidence.
5. Apply the smallest root-cause fix. Do not mask failures with broad catches, silent defaults, weakened tests, or debug-only behavior.
6. Add a regression test at the cheapest layer that reproduces the defect.
7. Run focused tests and `flutter analyze`, then full `flutter test` when feasible. For Flutter code edits, hot reload/restart the running app when available.
8. Review the final diff for unrelated edits, secrets, legacy role regressions, and changed API contracts.
9. For asynchronous UI paths, check that `BuildContext` is not used after an `await` without a fresh `mounted` guard, failures are surfaced, and owned controllers/subscriptions are disposed.

## Standards and anti-patterns

- Do not treat a browser GET as proof that an API POST/login flow works.
- Do not infer a backend root cause from a generic error response; use server logs or the backend maintainer's evidence.
- Do not expose credentials or personal data in diagnostic output.
- Do not make broad refactors while fixing a localized bug.
- Do not report tests or manual checks as successful unless they were actually run.

## Upstream reference

The upstream [`async-safety` skill](https://github.com/zakariaf/Flutter-Skills/tree/main/skills/async-safety) was reviewed; its applicable mounted-context and surfaced-error checks are included here without imposing a new async framework.
