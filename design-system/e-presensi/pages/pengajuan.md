# Pengajuan (Leave & Permit Request) — page overrides

> **Status: IMPLEMENTED and connected** to `POST /absensi/approval-requests` (with the attachment) and
> `GET /leave-requests`. Differences from the text below: "Izin" also asks for *Jenis izin*
> (Sakit / Khusus); "Pengajuan saya" sits below the form: newest first, five rows + "Lihat semua",
> status pill, reviewer, note, and "Lihat lampiran" (image or PDF, full screen, zoomable; also on
> the approval card). Attachments are never kept on the device.
> Read with `../MASTER.md`. Rules here override MASTER for this screen only.
> Code: `lib/features/requests/views/submission_page.dart` and `lib/features/requests/widgets/`,
> shared `pickDate()` in `lib/shared/widgets/adaptive_date_picker.dart`, Indonesian dates in
> `lib/shared/formatting/indonesian_date.dart` (also used by Riwayat).

## 1. Scope and facts from the code

- Types: **Cuti** and **Izin** only (`_submissionTypes`). No Lembur.
- Fields: jenis, tanggal mulai, tanggal selesai, alasan (required, max 250), lampiran (optional, PDF/JPG/JPEG/PNG, max 5 MB).
- Rules that stay unchanged:
  - start date ≥ today;
  - end date ≥ start date;
  - changing the start date to after the end date clears the end date;
  - last selectable date is 31 December 2100;
  - duration = calendar days, inclusive;
  - the 5 MB limit is checked on both the reported size and the streamed bytes.
- **No request endpoint exists** (`AppRoutes` has only login, logout and me). Submitting validates the form and then reports that it is not connected. There is no list of the user's requests and no status tracking.
- Roles:
  - pekerja and manager use the same `SubmissionPage()`, with no role parameter;
  - pengawas has no Pengajuan tab. Its "Approval" tab (`ApprovalPage`) is a placeholder and is **outside this redesign**.
- The tab stays alive across tab switches (`IndexedStack`), so form input is kept when switching tabs.

## 2. Layout

The screen is a tab with a bottom navigation bar, so there is **no sticky action bar** (MASTER §4: never both). The primary button closes the form inline.

```
AppPageHeader "Pengajuan" (centered, notification button)
┌ max width 640, gutter padding ──────────────────┐
│ Jenis pengajuan *                               │  labelLarge
│ [   Cuti   |   Izin   ]                         │  native segmented, none selected
│ (error: Pilih jenis pengajuan.)                 │
│                                                 │
│ Tanggal mulai *                                 │  stacked, full width
│ [ Senin, 7 Desember 2026                    ▾ ] │
│ Tanggal selesai *                               │
│ [ Rabu, 9 Desember 2026                     ▾ ] │
│ Durasi 3 hari kalender                          │  bodySmall, muted (live region)
│                                                 │
│ Alasan *                                        │
│ [                                             ] │  multiline, 3–6 lines
│ [                                             ] │
│                                         12/250  │  native counter
│                                                 │
│ Lampiran (opsional)                             │
│ PDF, JPG, atau PNG. Maksimal 5 MB.              │  helper text
│ [ Pilih file ]                                  │  OutlinedButton
│   — or, when selected —                         │
│ ┌ surat-cuti.pdf                              ┐ │  name wraps to 2 lines
│ │ 1,2 MB             [Lihat]   [Hapus]        │ │  "Lihat" only for images
│ └─────────────────────────────────────────────┘ │
│                                                 │
│ [          Kirim pengajuan                    ] │  FilledButton, min 52
│ [          Kosongkan formulir                 ] │  TextButton, min 48
│ ⓘ Pengajuan belum dapat dikirim: layanan…       │  inline, only after a valid submit
└─────────────────────────────────────────────────┘
```

- No info banner, no dashed upload box and no per-field icon chips. Only functional icons are kept: picker chevron, file type, and remove.
- All colors, radii and spacing come from tokens (`AppSpacing`, `AppRadius`, `AppSizes`, theme `InputDecorationTheme`). Do not use a local `_inputDecoration`, custom shadows or custom date-picker theming.
- Title "Pengajuan" matches the tab label. The old "Pengajuan Cuti & Izin" truncated from 1.3× upward.

## 3. Controls per platform

| Element | Android (M3) | iOS (HIG) |
|---|---|---|
| Jenis | `SegmentedButton` (`emptySelectionAllowed`) | `CupertinoSlidingSegmentedControl` (groupValue null) |
| Jenis at large text (text-adjusted width < 210) | Vertical `ListTile` options with a check icon, the same as the Riwayat period selector | same |
| Date field tap | `showDatePicker` using the app theme. Calendar-only (no keyboard toggle) when the text-adjusted width is under 120, because Flutter's header overflows at 320dp × 3.0× | `CupertinoDatePicker` (date mode, d-m-y) in a bottom popup with only "Batal" / "Selesai"; the field name is announced as the popup's route name (no visible title, so the bar fits at 3.0×) |
| Clear-form confirm | `showAppConfirmDialog` (destructive) | same (Cupertino alert) |
| File picker | `file_picker` (system UI) | same |

Add one shared `pickDate()` helper (MASTER §8). It keeps the same min, max and initial date rules on both platforms.

## 4. Fields

- **Visible label plus `*`** for required fields. The date values are read-only buttons, not text inputs, and screen readers announce them as "Tanggal mulai, belum dipilih, tombol" or "Tanggal mulai, Senin 7 Desember 2026, tombol".
- Date format: "Senin, 7 Desember 2026", the same Indonesian month names as Riwayat. The old `dd/mm/yyyy` format is replaced.
- Durasi: "Durasi 3 hari kalender". It is shown only when both dates are set, and calendar days are stated explicitly. Work days are not computed, because no holiday or schedule data exists.
- Alasan: `TextInputType.multiline`, sentence capitalization, `maxLength: 250` with the native (accessible) counter.
- Lampiran:
  - the name wraps up to 2 lines;
  - the size uses an Indonesian decimal comma;
  - "Lihat" opens a preview **for images only**. A PDF has no in-app viewer, so no "Lihat" button is shown for it;
  - "Hapus" removes the file without confirmation, since re-picking is easy;
  - errors (too large, picker failed) appear **inline under Lampiran** in error color, with a live region, instead of a snackbar.

## 5. States and flow

| State | Trigger | UI |
|---|---|---|
| Empty | Initial | Nothing selected. Button enabled. No duration line. |
| Invalid submit | "Kirim" with missing fields | Each field shows its message below it. The page scrolls to and focuses the first invalid field. |
| Valid, no endpoint (**current**) | "Kirim" with a valid form | Inline notice under the buttons: "Pengajuan belum dapat dikirim karena layanan pengajuan belum tersedia. Data Anda tetap tersimpan di formulir." The form is **not** cleared. No success is shown. |
| Attachment error | Picking a file > 5 MB, or picker failure | Inline error under Lampiran. Any previous attachment is kept. |
| Clear form | "Kosongkan formulir" | Disabled while the form is untouched (never an enabled button that does nothing). Otherwise confirm, then reset everything, including errors. |

Built later, **with the endpoint only** (not in this redesign):
- Confirm summary before sending (type, dates, duration, attachment name), shown in an adaptive dialog.
- Sending: button disabled with a 20 dp adaptive progress indicator; no double submit.
- Success: haptic, snackbar "Pengajuan terkirim", form reset, then the new item appears in "Pengajuan saya".
- Server error: inline message plus "Coba lagi", with the form kept.
- "Pengajuan saya" list with status pills (Menunggu / Disetujui / Ditolak) following the MASTER list pattern, plus pull-to-refresh. Placement and approver text are to be decided when the backend workflow is known.

### Pengajuan saya (documented only)

Build this only when the backend provides list and status endpoints. Do **not** show an empty list before then.

- **Needs from the API:**
  - the user's own requests: id, type, start and end dates, reason, attachment presence or URL, submitted-at, status (Menunggu / Disetujui / Ditolak / Dibatalkan if supported), reviewer note;
  - pagination;
  - the approval workflow itself, meaning who reviews. That text must come from the backend, never be hard-coded.
- **Placement:**
  - a section below the form titled "Pengajuan saya", newest first, max 5 rows plus "Lihat semua" if the list is long;
  - **or** a segmented "Formulir / Pengajuan saya" switch at the top, if the list becomes the main use.
  - Decide this with real data.
- **Rows** follow the MASTER list pattern:
  - title: type plus date range;
  - subtitle: duration and submitted date;
  - trailing: a status pill with icon and text.
  - Each row is one semantics node.
- **Detail:** a bottom sheet with every field and the reviewer note. Cancellation is offered only if the API supports it, and it is confirmed.
- **States:** loading uses skeleton rows; empty shows "Belum ada pengajuan"; error shows an inline message with "Coba lagi". Pull-to-refresh is added together with the endpoint.

## 6. Roles

- Pekerja and manager: identical form. No role-specific UI is needed.
- Pengawas: no Pengajuan tab. Its Approval tab is out of scope.
- The old banner text "diproses oleh Pengawas Fungsi dan Manager" stated an approval chain that the code does not define, and it reads oddly for a manager. It is removed until the backend defines the workflow.

## 7. Accessibility

- Reading order: Jenis → Tanggal mulai → Tanggal selesai → Durasi → Alasan → Lampiran → buttons → notice.
- Every control is at least 48 dp. The old "Reset Form" button was 40 dp tall.
- No truncation at any text scale. The old date fields truncated label and hint even at 1.0× on 320–360 dp screens.
- Errors are text and color, never color alone. Decorative icons are excluded from semantics.
- Keyboard: tapping outside dismisses it; the focused field and its error stay visible; `textInputAction` is set.

## 8. Validation (done)

- Widget tests:
  - 7 device profiles × Android/iOS × text scales 1.0 / 1.3 / 2.0 / 3.0, with no exceptions, no clipped or ellipsized text, touch targets ≥ 48 and width ≤ 640;
  - type selection, both pickers (mocked), and date rules (start ≥ today, clearing the end date, duration across month and year change);
  - validation messages and focus on the first invalid field;
  - attachment pick, remove, too large and picker failure, plus image-only "Lihat";
  - the not-connected notice, and the form not being cleared;
  - clear-form confirmation (shown only when the form is dirty);
  - semantics (labels, buttons, live regions).
- Existing tests: `submission_page_test.dart` is rewritten. `dashboard_navigation_pages_test` only changes the text it looks for on the Pengajuan tab (`notifications_page_test` needed no change).
- Android Emulator: pickers, keyboard, file picker, and font scale 1.0 / 2.0. iOS Simulator: pending (needs a Mac).

### Known limitations
- Material picker, counter and dialog strings are English ("Cancel", "OK", "December", "characters remaining"). The app registers no `flutter_localizations` / Indonesian locale; fixing that is an app-wide `main.dart` change, decided separately.
- Flutter's Material picker ellipsizes the month label ("December 20…") at 2.0× or larger. That text is inside a framework widget.
