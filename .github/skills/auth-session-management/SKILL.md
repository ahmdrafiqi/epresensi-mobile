---
name: auth-session-management
description: "Use when implementing or debugging login, logout, token persistence, session restoration, remembered email, or authentication API behavior in the Flutter e-Presensi app."
---

# Authentication and session management

## When to use

- Changing login/logout flows, token handling, secure persistence, or splash restoration.
- Changing `AuthService`, `AuthSession`, `SessionStore`, or related UI.
- Investigating session expiry, offline restoration, or invalid stored data.

## Procedure

1. Read `AuthService`, `AuthSession`, `SessionStore`, `SecureSessionStore`, login/splash screens, and their tests.
2. Preserve the separation between authentication operations, the session-store interface, secure-storage implementation, and UI navigation.
3. Verify the backend contract for login, current-user validation, logout, token format, and expected HTTP statuses before changing requests.
4. Store only the minimum session data required. Continue using `flutter_secure_storage` for session credentials; do not move tokens to preferences or plain files.
5. Define each transition explicitly: login success, invalid credentials, malformed response, expired/rejected session, network unavailable, logout success, and local-clear failure.
6. Clear invalid or revoked credentials as current behavior requires; do not erase a valid cached session solely because a temporary connectivity request fails unless product requirements change.
7. Keep remembered-email behavior separate from the secret session token.
8. Test request details and each state transition with injected clients/stores; then run `flutter analyze` and `flutter test`.

## Standards and anti-patterns

- Never place passwords or tokens in logs, route arguments, analytics, crash reports, or source control.
- Never treat successful login as proof that the server authorized unrelated protected operations.
- Preserve explicit errors for secure-storage and parsing failures; do not silently report login success.
- Avoid changing credential lifecycle, offline behavior, or logout semantics as incidental refactoring.
- Do not persist a token before validating that the response includes a usable token and valid user.
