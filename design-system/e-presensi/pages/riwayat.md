# Riwayat (History) — page overrides

> Read with `../MASTER.md`. Rules here override MASTER for this screen only.
> Code: `lib/features/history/` (shared by the pekerja, manager and pengawas tabs).

## 1. Status

| Part | State |
|------|-------|
| Period selector (Minggu / Bulan / Tahun) + date range | **Built**: computed from the device date |
| Ringkasan (6 tiles) | **Built**: values are "—" until a history endpoint exists |
| Daftar presensi | **Built**: empty / loading / error states only |
| List rows, detail sheet, pull-to-refresh | **Specified below, not built**: build together with the endpoint |

Never show sample rows, invented counts, percentages or charts. Without an endpoint the screen shows the empty state.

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
│ ⓘ Data riwayat belum tersedia.                 │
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
- When the endpoint exists, changing the period refetches. Keep the previous values visible with the loading state. Do not clear to "—" first.

## 4. Ringkasan

- Six text-only tiles, in this order: Hadir, Tepat Waktu, Terlambat, Izin, Cuti, Tanpa Keterangan. Do not add icons, colors per status, donuts or progress bars.
- Each tile is one semantics node: "Hadir, belum tersedia", "Hadir, memuat" or, with data, "Hadir, 12 hari".
- Values are counts of days ("12"), not percentages, unless the API defines a percentage.
- Loading: static skeleton bar in place of the value, with no shimmer. Error: footer text plus a "Coba lagi" button.

## 5. Daftar presensi rows (not built)

Build these only together with the history endpoint.

- Group rows by date, newest first. Each group has a sticky-free section label ("Senin, 7 Desember 2026").
- A row is one tappable `ListTile`-sized element, at least 56 dp:
  - **leading**: a date block (day number plus a short day name);
  - **title**: a status pill with an icon and text (`AppStatusColors`: Hadir, Terlambat, Izin, Cuti, Tanpa Keterangan). Status is never shown by color alone;
  - **subtitle**: "Masuk 07.58 · Pulang 17.02", or "Pulang —" if the check-out is missing;
  - **trailing**: a chevron on Android only. iOS uses a disclosure indicator in the same position.
- One semantics node per row: "Senin 7 Desember, Hadir, masuk 07.58, pulang 17.02. Ketuk untuk detail."
- At 3.0× text, the pill and the times stack vertically. Nothing may truncate except the location address in the detail view.
- Use lazy rendering (`SliverList`) once there are more than about 50 rows. Paginate by period if the API supports it.

## 6. Detail (not built)

- Open it from a row as a modal bottom sheet: Material `showModalBottomSheet` with a drag handle, or a Cupertino sheet on iOS. Do not push a full page.
- Content, top to bottom:
  1. the date and the status pill;
  2. Masuk: time, photo thumbnail and location (address or coordinates, shown smaller);
  3. Pulang: the same three fields, or "Belum presensi pulang";
  4. a note for Izin or Cuti, if the API returns one.
- Photos open full-screen on tap and need alt text ("Foto presensi masuk, 7 Desember 2026").
- Show only fields the API actually returns. Do not show "Anti Fake GPS" or verification badges until those features exist (see the project memory note).

## 7. Refresh (not built)

- Add pull-to-refresh (`RefreshIndicator` or `CupertinoSliverRefreshControl`) **only** with the endpoint. While no endpoint exists, a refresh gesture would do nothing, so the screen does not offer one.
- Error states keep the "Coba lagi" button as the non-gesture alternative.

## 8. Accessibility checks

- Reading order: period control → range → Ringkasan header → each tile → footer → Daftar header → list message or rows.
- Section headers are semantic headers. Decorative icons are excluded from semantics.
- Verified with no overflow or clipped text at 1.0 / 1.3 / 2.0 / 3.0 × 7 device sizes × Android/iOS (`test/features/history/views/history_page_test.dart`).
