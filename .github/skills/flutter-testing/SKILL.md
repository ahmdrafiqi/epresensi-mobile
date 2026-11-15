---
name: flutter-testing
description: "Use when writing, updating, or debugging Flutter/Dart tests for e-Presensi models, HTTP services, authentication, role routing, widgets, or session flows."
---

# Flutter testing for e-Presensi

## When to use

- Adding or changing unit, service, model, widget, or flow tests.
- Diagnosing a test compile error, flaky test, or behavior regression.
- Choosing the smallest test layer that verifies a change.

## Procedure

1. Inspect existing tests under `test/` and follow their `flutter_test`, `MockClient`, and in-memory `SessionStore` patterns.
2. Test pure parsing/normalization as model tests; test HTTP contracts through injected `http.Client`; test user-visible transitions with widget tests.
3. Assert observable outcomes and important request contracts (method, URL, headers, JSON body), not private implementation details.
4. Cover success, malformed input, rejected credentials/roles, network/server failures, and edge cases that affect the changed behavior.
5. Keep tests deterministic and offline. Do not call production APIs or depend on real credentials, current time, or network availability.
6. Run the focused test file first, then `flutter test` and `flutter analyze`.
7. Report any pre-existing failure distinctly; do not conceal it by weakening or deleting a test.

## Standards and anti-patterns

- Prefer the repository's existing `MockClient`/fake-store seams; do not add a mocking or test package without need.
- Avoid giant tests that assert unrelated flows, fragile timing delays, and snapshots that do not verify behavior.
- Do not assert on secrets; use synthetic tokens/passwords and never print them.
- Do not change expected API fields to fit the implementation without checking the documented contract.
- Do not introduce Riverpod/Bloc test harnesses into this project unless the app intentionally adopts that architecture.

## Upstream reference

The upstream `testing-strategy` skill in [zakariaf/Flutter-Skills](https://github.com/zakariaf/Flutter-Skills/tree/main/skills/testing-strategy) was reviewed. This project-specific workflow keeps only the testing principles that apply to the existing Flutter test suite and does not assume Drift, Riverpod, or a generated test stack.
