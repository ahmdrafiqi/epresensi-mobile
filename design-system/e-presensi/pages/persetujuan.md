# Persetujuan / Validasi — page overrides

> **Status: IMPLEMENTED (2026-12-19).** Read with `../MASTER.md`.
> Code: `lib/features/approval/`. One page for two roles: "Validasi" tab (pengawas) and "Persetujuan", pushed from the manager home with a back button.

## Structure

1. `AppPageHeader` (title, notifications).
2. Segments **Menunggu** (earliest start first) and **Selesai** (latest first).
3. One card per request: name, NOPEK, status pill (color + icon + text), type, dates, reason.
4. Waiting cards: **Tolak** (outlined, error color) and **Setujui** (filled) side by side; stacked with Setujui first when the text-adjusted width is under 240 dp.

## Behavior

- Both decisions open a bottom sheet with an optional note (250 characters) and an explicit "Ya, setujui" / "Ya, tolak". The approve sheet says that quota is deducted.
- One decision at a time; all other decision buttons are disabled while it is sent.
- After every decision the list is loaded again, and the message follows the status the server recorded. A lost answer is never reported as a failure when the decision was saved.
- A refusal (for example, not enough quota) appears on the card, which stays in Menunggu.
- The user's own request has no buttons, only an explanation.
- No counts on the home screens: the list is loaded only when opened.
- States: loading, empty per segment, error with "Coba lagi", ended session with "Login ulang", pull to refresh.
