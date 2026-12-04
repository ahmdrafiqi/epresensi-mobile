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

<!-- POLISHED-UI-SKILLS:BEGIN -->
# Polished UI Skills

Build product-specific, usable, accessible, responsive/adaptive UI. Detect the platform/framework first.

## Workflow
1. Understand product, task, platform, framework, existing tokens/components, and conventions.
2. Constrain hierarchy, type, color, spacing, radius, surfaces, icons, and controls.
3. Implement for the environment: responsive web or adaptive/touch-first mobile.
4. Complete relevant default, hover (web), focus, pressed, selected, disabled, loading, success, error, empty, and offline states.
5. Audit accessibility, content resilience, platform behavior, and visual restraint.

## Platform
- **Web:** responsive CSS, intrinsic layout, keyboard/pointer interaction, visible focus, semantic HTML.
- **React Native / Expo / Flutter:** mobile layout, touch, keyboard/IME, safe areas/insets, system gestures, adaptive layouts, target OS conventions.
- **SwiftUI / UIKit:** iOS navigation, Dynamic Type, safe areas, sheets, tab bars, familiar system behavior.
- **Jetpack Compose / Android Views:** Material/Android conventions, adaptive windows, system back, edge-to-edge/insets, large text.
- Do not copy desktop UI into a phone. Do not make iOS and Android identical when platform conventions improve usability.

## Visual rules
- Prefer hierarchy, whitespace, typography, imagery, and grouping before extra cards, borders, shadows, gradients, glow, pills, or badges.
- Avoid generic purple/indigo gradients, decorative glow, emoji UI chrome, card-everything layouts, rainbow accents, and meaningless status dots.
- Treat these as warning signs, not absolute bans.
- Prefer existing project components and semantic tokens.
- Never rely on web hover as a mobile interaction.
- Never shrink text or touch targets just to fit more content.

## Concept, content & motion
- For new or brand-led UI, write one line first: "This interface is a ___ that ___." Discard the first two obvious ideas, name 2-3 signature moments, and keep the first viewport to one loud idea and one primary action.
- Never invent stats, testimonials, logos, or fake live data. Use clearly marked placeholders.
- Write specific copy; avoid hype words (seamless, unlock, elevate, supercharge, all-in-one). Name buttons by action.
- Also watch for dark + gold "luxury", tiny uppercase mono labels with // or brackets, numbered nav, gradient-text headlines, and hero/logos/3-cards/testimonial skeletons.
- Use named motion tokens, animate transform/opacity, and provide a reduced-motion fallback.
- Verify in a real render when possible (about 1440px and 390px), score honestly, and state what you could not verify.

## Accessibility
- Use semantic/native controls with meaningful names, labels, roles, and states.
- Web: keyboard access, visible focus, logical DOM order, readable contrast.
- Mobile: screen-reader semantics, text scaling/large text, logical focus order, comfortable touch targets.
- Do not communicate essential meaning through color, animation, haptics, or sound alone.
- Respect reduced-motion and platform accessibility preferences.

## Responsive/adaptive resilience
- Web: test narrow mobile, tablet/laptop, and wide desktop.
- Mobile: test relevant phone/tablet/foldable sizes, orientation, safe areas, and keyboard states.
- Test long labels, localization, zero/one/many results, missing media, slow/offline loading, and large text.
- Avoid fixed heights for content that can grow.

## Pre-ship gate
- [ ] Clear task and primary action
- [ ] Product-specific visual identity
- [ ] Systematic visual tokens
- [ ] Correct platform/framework conventions
- [ ] No accidental overflow/clipping
- [ ] Complete relevant interaction states
- [ ] Keyboard/pointer or touch/gesture flow works
- [ ] Navigation/back behavior is predictable
- [ ] Accessibility semantics, labels, focus, text scaling, and non-color cues
- [ ] Safe areas/insets/keyboard behavior on mobile
- [ ] Loading/error/empty/offline states considered
- [ ] Final platform-specific audit completed
<!-- POLISHED-UI-SKILLS:END -->
