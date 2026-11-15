---
name: laravel-rest-api
description: "Use when integrating, debugging, or changing REST API calls from the Flutter e-Presensi client to its separate Laravel 11/PHP 8.3/MySQL backend, including JSON contracts, HTTP errors, endpoint URLs, and request tests."
---

# Laravel REST API integration

## When to use

- Adding or changing an endpoint request or response model.
- Diagnosing HTTP status, JSON parsing, timeout, or connectivity errors.
- Coordinating a client change with the separately maintained Laravel backend.

## Procedure

1. Inspect the existing `AuthService`, `ApiConstants`, model parsing, and related `MockClient` tests before editing.
2. Establish the exact endpoint, HTTP verb, headers, body, response envelope, error statuses, and auth requirements from backend documentation or the backend owner. Do not infer the contract from an endpoint opened in a browser.
3. Keep URL construction and HTTP calls within existing service/API boundaries; use `package:http` unless a dependency change is explicitly approved.
4. Parse JSON defensively at the service/model boundary. Validate required keys and types; handle optional fields explicitly.
5. Distinguish network/timeout failures, non-2xx responses, malformed JSON, and application-level error payloads. Surface useful messages without returning success-shaped fallbacks.
6. Inject or reuse the existing HTTP client seam so tests can use `MockClient` without network access.
7. Test method, URL, headers, encoded payload, valid response, validation error, malformed response, and representative server/network failures.
8. Run targeted API tests, `flutter analyze`, and the full test suite when practical.

## Standards and anti-patterns

- Use HTTPS for deployed services. Keep development-only HTTP opt-ins explicit and narrow.
- Treat Laravel as a separate codebase: do not modify migrations, controllers, routes, or `.env` files in this Flutter repository.
- Never guess API keys, response fields, status semantics, or bearer-token rules; ask the backend owner when the contract is unavailable.
- Never log credentials, authorization headers, full sensitive request/response bodies, or personal data.
- Do not retry non-idempotent requests blindly, swallow exceptions, or convert parsing failures into empty success values.
- Do not duplicate endpoint strings or create another HTTP client abstraction without a demonstrated need.
