# E-Presensi Mobile project instructions

## Project context

- This repository is a Flutter/Dart mobile client. The Laravel 11, PHP 8.3, and MySQL backend is maintained separately; do not assume its source or undocumented API behavior is available here.
- Preserve the existing feature-first layout under `lib/features/`, shared models/widgets under `lib/shared/`, and app routing/theme under `lib/app/`.
- State is currently managed with Flutter `StatefulWidget`/`setState`; navigation uses `MaterialApp.onGenerateRoute` and `AppRoutes`.
- API requests use `package:http`; authentication/session code is in `features/auth/data/`, and credentials are stored through `flutter_secure_storage`.
- Do not add Riverpod, Bloc, GetX, `go_router`, Dio, or another architectural dependency unless the user asks and the change is evaluated against current patterns first.

## Coding conventions

- Read the existing implementation and tests before changing behavior. Prefer small, local changes that preserve the current architecture.
- Keep API JSON parsing at model/service boundaries. Validate required fields and surface actionable errors; never silently substitute successful-looking values.
- Keep secrets, passwords, bearer tokens, and sensitive personal data out of source, logs, test output, screenshots, and commit messages.
- Treat the backend as the authority for authentication and authorization. Client-side role routing is UI behavior, not an access-control boundary.
- Preserve the supported role names `pekerja`, `pengawas`, and `manager`. Keep any legacy API mapping explicit and covered by tests.
- Use HTTPS for deployed API endpoints. Do not loosen TLS or Android cleartext settings to work around a server configuration issue.
- Format changed Dart files with `dart format`. Follow the existing `flutter_lints` configuration; do not suppress diagnostics without a narrow, documented reason.

## Verification

- Run the most relevant tests first, then `flutter test` and `flutter analyze` for behavior or source changes.
- Add or update tests for API parsing, session transitions, role routing, and user-visible outcomes affected by a change.
- Do not claim a check passed unless it was run; report unrelated baseline failures separately.
- For Flutter code changes, hot reload or hot restart the active app when a Dart tooling session is available.
