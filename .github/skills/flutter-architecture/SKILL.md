---
name: flutter-architecture
description: "Use when changing Flutter project structure, feature boundaries, state ownership, routing, or dependency choices in e-Presensi. Preserve the existing feature-first architecture, StatefulWidget/setState state, named Navigator routes, and package:http services; do not impose Riverpod, Bloc, GetX, go_router, or extra layers."
---

# Flutter architecture for e-Presensi

## When to use

- Adding or moving a screen, model, service, or shared widget.
- Deciding where feature logic and reusable code belong.
- Changing state ownership, route handling, dependencies, or startup flow.
- Reviewing whether a refactor fits this repository.

## Verified architecture

- `lib/app/` owns app-wide routing and theme.
- `lib/features/<feature>/` groups feature screens, data, models, and widgets.
- `lib/shared/` contains models and widgets shared across features.
- Screens currently use Flutter stateful widgets and `setState`; do not assume an external state-management package.
- `MaterialApp.onGenerateRoute` and `AppRoutes` provide named route handling.
- Authentication uses `AuthService`, a `SessionStore` abstraction, and a secure-storage implementation.

## Procedure

1. Inspect the nearest feature, its callers, related route declarations, and tests before choosing a location.
2. Keep feature-specific presentation and behavior in that feature. Put a type in `shared/` only when multiple features genuinely use it.
3. Keep asynchronous API/session work in the existing service boundary; keep widgets responsible for presentation and user interaction.
4. Reuse existing route constants and route arguments. Update route generation and every call site together.
5. Add an abstraction only when it provides a needed test seam or isolates a real external boundary.
6. If proposing a new state-management or routing dependency, first explain the present limitation, migration scope, and benefits; wait for explicit approval before adding it.
7. Update the smallest relevant tests, then run `flutter analyze` and `flutter test`.

## Standards and anti-patterns

- Preserve the feature-first layout and existing naming conventions.
- Avoid moving many files or adding domain/use-case/repository layers for a one-off operation.
- Do not create a second source of truth for session, user, or role state.
- Do not bypass `AppRoutes` with scattered literal dashboard paths.
- Do not let a UI refactor silently change API contracts, role routing, persistence, or logout behavior.
- Do not introduce Riverpod, Bloc, GetX, Provider, GetIt, or `go_router` by default.

## Upstream reference

The upstream `flutter-architecture` skill in [zakariaf/Flutter-Skills](https://github.com/zakariaf/Flutter-Skills/tree/main/skills/flutter-architecture) was reviewed and adapted to this app. Its Riverpod/repository/go_router prescriptions are intentionally not imported because they do not match the current project.
