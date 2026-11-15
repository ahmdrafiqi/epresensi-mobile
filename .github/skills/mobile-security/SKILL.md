---
name: mobile-security
description: "Use when reviewing or changing Flutter mobile security, secure storage, API transport, authentication data, permissions, logging, privacy, or release configuration in e-Presensi."
---

# Mobile application security

## When to use

- Handling credentials, personal information, API transport, storage, permissions, or logs.
- Reviewing Android/iOS configuration or release behavior.
- Assessing whether a security-related code change protects a mobile client appropriately.

## Procedure

1. Trace the data being handled, its source, where it is stored, where it is sent, and which component is authoritative.
2. Keep session secrets in `flutter_secure_storage`; inspect platform-specific plugin configuration before proposing storage changes.
3. Require HTTPS for deployed API traffic. Diagnose certificate/server problems rather than disabling TLS validation or enabling broad cleartext traffic.
4. Minimize sensitive data in memory and persist only what the app requires.
5. Redact passwords, tokens, authorization headers, and personally identifiable information from logs, errors, tests, and diagnostics.
6. Treat local role checks and hidden UI as untrusted. Backend authorization and validation remain the security boundary.
7. Review changed Android/iOS permissions and manifest settings for least privilege.
8. Add tests for safe error handling and non-disclosure where relevant; run `flutter analyze`, relevant tests, and inspect the final diff/configuration.

## Standards and anti-patterns

- Never commit credentials, production tokens, signing keys, or populated environment files.
- Never use `badCertificateCallback`, trust-all certificate code, or a broad HTTP downgrade as a connectivity workaround.
- Never rely on client-side authorization to secure server data or operations.
- Do not leak raw server exceptions or full response bodies to users.
- Do not expand permissions or weaken platform storage protections without a documented requirement.

## Scope note

This skill guides the Flutter client. Laravel API authorization, database security, and server secrets must be reviewed in the backend repository by its maintainers.
