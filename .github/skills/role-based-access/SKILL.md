---
name: role-based-access
description: "Use when editing role parsing, dashboard routing, role-specific navigation, or role-gated UI for pekerja, pengawas, and manager in e-Presensi."
---

# Role-based access and navigation

## When to use

- Adding or changing supported roles, dashboard routes, or role-dependent navigation.
- Parsing a role from Laravel responses or restoring it from a stored session.
- Reviewing access behavior or tests for different account roles.

## Procedure

1. Inspect `UserModel.fromJson`, `AppRoutes.dashboardForRole`, dashboard route generation, role-specific navigation, and existing tests.
2. Preserve the supported canonical roles exactly: `pekerja`, `pengawas`, and `manager`.
3. Normalize case/whitespace at the model or routing boundary consistently with existing code.
4. Keep any legacy server-role mapping explicit, localized at the API/model boundary, and covered by a compatibility test; do not spread legacy values through UI.
5. Route each supported role to its existing dashboard and keep unsupported roles on the existing safe error/login path.
6. Update role parser, login, restored-session, dashboard-navigation, and profile tests as affected.
7. Verify every supported role and an unknown role, then run `flutter analyze` and `flutter test`.

## Standards and anti-patterns

- Do not rename, alias, or remove `pekerja`, `pengawas`, or `manager` without an explicit request and a coordinated API contract change.
- Treat client-side role checks as presentation/navigation only; Laravel must enforce authorization on protected API operations.
- Never default an unknown or missing role to a more privileged role or a success dashboard.
- Avoid role comparisons using display labels or scattered string literals when the existing role-routing helper applies.
- Do not modify the backend from this client repository.
