# Riwayat (History) — page overrides

> Read with `../MASTER.md`. Rules here override MASTER for this screen only.
> Code: `lib/features/history/` (shared by the pekerja, manager and pengawas tabs).

## 1. Status

| Part | State |
|------|-------|
| Period selector (Minggu / Bulan / Tahun) + date range | **Built**: computed from the device date |
| Ringkasan (6 tiles) | **Built**: server counts; a number the server does not give is "—" |
| Daftar presensi | **Built**: rows, empty, loading and error states |
| Pull-to-refresh, reload when the tab is opened again | **Built** |
| Detail sheet | **Not built**: the API has no further details |

Data: `GET /attendance/history` (docs/KEBUTUHAN_API_BACKEND.md, D1). Until the backend branch `fitur/api-mobile` is deployed, the screen shows the error state with the server message.

Never show sample rows, invented counts, percentages or charts. A failed load is an error, never an empty state.

## 2. Layout

```
AppPageHeader "Riwayat" (centered, notification button)
┌ max width 640, gutter padding ─────────────────┐
│ [ Minggu | Bulan | Tahun ]                     │
│ Bulan ini                                      │  titleSmall
│ 1–31 Desember 2026                             │  bodyMedium
│                                                │
│ Ringkasan                                      │  DashboardSectionHeader
│ ┌ Hadir ──┐ ┌ Tepat Waktu ┐                    │  2 columns (1 column when
│ │ —       │ │ —           │                    │  text-adjusted width < 260)
│ ┌ Terlambat ┐ ┌ Izin ┐ ┌ Cuti ┐ ┌ Tanpa Ket. ┐  │
│ ⓘ Angka bertanda — belum tersedia dari server. │
│                                                │
│ Daftar presensi                                │
│ ┌──────────────────────────────────────────┐   │
│ │  Belum ada riwayat presensi              │   │
│ └──────────────────────────────────────────┘   │
└────────────────────────────────────────────────┘
```

## 3. Period

- The initial selection is **Minggu** (current week).
- **Minggu**: Monday to Sunday of the week containing today. **Bulan**: day 1 to the last day of the month. **Tahun**: 1 January to 31 December.
- Compute with `DateTime(y, m, d ± n)` (DST-safe). `HistoryPeriod.rangeFor` is the only source.
- Format: "1–31 Desember 2026", "30 November – 6 Desember 2026", "29 Desember 2025 – 4 Januari 2026". The screen reader says "sampai" instead of the dash. The range label is a live region.
- Control: Material `SegmentedButton` on Android and `CupertinoSlidingSegmentedControl` on iOS, both at least 48 dp tall. When the text-adjusted width is under 210, use a vertical list of `ListTile` options with a check icon on the selected one.
- Changing the period refetches and shows the skeletons: old values must not appear under a new date range. Refreshing the same period keeps its values visible. Late answers of another period are ignored.

## 4. Ringkasan

- Six text-only tiles, in this order: Hadir, Tepat Waktu, Terlambat, Izin, Cuti, Tanpa Keterangan. Do not add icons, colors per status, donuts or progress bars.
- Each tile is one semantics node: "Hadir, belum tersedia", "Hadir, memuat" or, with data, "Hadir, 12 hari".
- Values are counts of days ("12"), not percentages, unless the API defines a percentage.
- Loading: static skeleton bar in place of the value, with no shimmer. Error: footer "Ringkasan gagal dimuat."; the list below explains it and has the one "Coba lagi" (or "Login ulang") button.

## 5. Daftar presensi rows

- One card per day, newest first: date ("Senin, 7 Desember 2026"), status pill (icon + server label), then "Masuk 07.58 · Pulang 17.02", with "—" for a missing time. Days without any time (izin, cuti) have no times line.
- Pill: Tepat Waktu success, Terlambat warning, Izin and Cuti info, Tanpa Keterangan error, anything else neutral.
- One semantics node per card. Cards are not tappable and have no chevron until a detail view exists.
- Rows are built lazily (`SliverList`), since a year can have 366.

## 6. Detail (not built)

- Open it from a row as a modal bottom sheet: Material `showModalBottomSheet` with a drag handle, or a Cupertino sheet on iOS. Do not push a full page.
- Content, top to bottom:
  1. the date and the status pill;
  2. Masuk: time, photo thumbnail and location (address or coordinates, shown smaller);
  3. Pulang: the same three fields, or "Belum presensi pulang";
  4. a note for Izin or Cuti, if the API returns one.
- Photos open full-screen on tap and need alt text ("Foto presensi masuk, 7 Desember 2026").
- Show only fields the API actually returns. Do not show "Anti Fake GPS" or verification badges until those features exist (see the project memory note).

## 7. Refresh

- Pull-to-refresh, plus a silent reload when the tab is opened again (there may be new attendance).
- The error state keeps "Coba lagi" as the non-gesture alternative.

## 8. Accessibility checks

- Reading order: period control → range → Ringkasan header → each tile → footer → Daftar header → list message or rows.
- Section headers are semantic headers. Decorative icons are excluded from semantics.
- Verified with no overflow or clipped text at 1.0 / 1.3 / 2.0 / 3.0 × 7 device sizes × Android/iOS (`test/features/history/views/history_page_test.dart`).
