# Dashboard Pengawas (role `pengawas`) — audit, proposal and implementation

> **Status: IMPLEMENTED (P1–P9 approved, 2026-12-06). Waiting for review.** Sections 1–11 below are the original audit and are kept for history; section 0 describes what was built and overrides them where they differ.
> Read with `../MASTER.md`. References: the approved `dashboard-manager.md` and the Pekerja home (`lib/features/dashboard/widgets/employee/`).
> Code today: `lib/features/dashboard/views/dashboard_pengawas.dart` (Beranda) and `lib/features/approval/views/approval_page.dart` (tab "Approval").

> **Update 2026-12-19:** `PengawasValidationNotice` was replaced by `ApprovalShortcut` ("Buka validasi", opens tab Validasi), and the Validasi tab now lists and decides requests. See `persetujuan.md`; it overrides the notice and Validasi rules below.

## 0. Implementation (approved decisions P1–P9)

### Final structure

**Beranda** (`PengawasHomeView`, same skeleton as Pekerja and Manager):
1. Pinned `EmployeeDashboardAppBar` (compact name on scroll, notifications) and `EmployeeProfileHero(roleLabel: 'Pengawas')` on a static red band. Only the cards animate in (`StaggeredEntranceList`).
2. `TodayAttendanceCard` (shared, unchanged): "Buka Presensi" opens tab Presensi.
3. `PengawasValidationNotice`: section header **"Validasi tim"** + card "Validasi belum tersedia" / "Informasi validasi tim akan tampil di sini setelah alur kerja dan kewenangan Pengawas ditetapkan serta terhubung ke server." No controls, no numbers; one screen-reader node.
4. `PengawasQuickAccess`: **Absensi** (→ tab Presensi) and **Riwayat** (→ tab Riwayat) only, using the shared `QuickActionTile` + `EqualColumns` (2 columns, 1 column when the text-adjusted width is under 130 dp).

**Tabs:** Beranda · Presensi · **Validasi** · Riwayat · Profil. Tab "Validasi" (`ApprovalPage`) is an information page with only: "Fitur validasi tim belum tersedia. Informasi pengajuan dan proses validasi akan ditampilkan setelah alur kerja serta kewenangan Pengawas ditetapkan dan terhubung ke server." No list, no request submission, no approval buttons.

**Back (P6):** `PopScope` — back on any other tab returns to Beranda; back on Beranda leaves the app.

### Files

| New | Changed | Deleted (P7) |
|---|---|---|
| `widgets/pengawas/pengawas_home_view.dart`, `pengawas_validation_notice.dart`, `pengawas_quick_access.dart`; `test/.../views/pengawas_dashboard_test.dart` | `views/dashboard_pengawas.dart`; `features/approval/views/approval_page.dart`; `widgets/dashboard_navigation_bar.dart` (`_pengawasItems` label only: "Approval" → "Validasi"); tests that referenced removed widgets; `manager_dashboard_test.dart` (P9, test only) | `inspector_summary.dart`, `inspector_validation_section.dart`, `dashboard_header.dart`, `dashboard_summary_backdrop.dart`, `attendance_breakdown_chart.dart`, `dashboard_metric_summary.dart`, `request_summary_card.dart`, `models/dashboard_request.dart`; tests `attendance_breakdown_chart_test`, `dashboard_header_test`, `role_quick_access_section_test` |

**Corrections to the audit (§7, §9):**
- `dashboard_section_state.dart` (`DashboardSectionStatus`) is **not** Pengawas-only: Pekerja (`attendance_summary`, `recent_activity`) and History use it. Kept.
- `lib/shared/widgets/quick_access_button.dart` and `section_title.dart` are now unused, but they live in the shared folder, so they were kept ("do not delete shared widgets"). Removing them needs a separate decision.
- No Pekerja or Manager file or shared widget changed. The only shared file touched is the Pengawas item list in `dashboard_navigation_bar.dart`.

### Tests and validation
- `pengawas_dashboard_test.dart`: header, content order, no placeholders, notice without controls, quick access exactly Absensi + Riwayat, static band, Validasi tab text, navigation (tabs, Buka Presensi, tiles, notifications), back behaviour, screen-reader order, and a 56-case matrix (7 devices × Android/iOS × 1.0/1.3/2.0/3.0) checking overflow, clipped text, 48 dp rendered targets and the Validasi tab.
- P9: the Manager `_expectTouchTargets` now measures rendered `InkResponse`/`ButtonStyleButton`/`IconButton` boxes. Self-tests show a target of 40×40 or 120×47 fails and 48×48 passes, and a temporary 40×40 bell made the Manager suite fail.
- Android emulator (temporary preview entrypoint, removed afterwards): layout at 1.0/2.0/3.0, TalkBack order, Absensi/Riwayat/Validasi/Profil/notifications navigation and back. iOS was not run on a device (Windows host); it is covered by the widget matrix only.

### Known issues
- `QuickActionTile` (shared, Pekerja/Manager/Pengawas) exposes `Semantics(button, excludeSemantics: true)` without `onTap`, so a screen-reader double-tap does nothing. Pre-existing; fixing it touches a shared widget and needs approval.
- Validation workflow and scope are not defined in the backend (§10); the notice and tab stay informational until then.
- Login server returns HTTP 500, so a real Pengawas account could not be checked end to end.

## 1. Summary

- Beranda is the **pre-redesign dashboard**. It is the same pattern the Manager had before its redesign, and **every block on it is a placeholder**:
  - four "—" metrics;
  - an empty pie chart;
  - four quick-access buttons that only show the snackbar "Validasi belum terhubung ke server.";
  - an empty list with "Belum ada pengajuan".
- The **Approval tab is a placeholder page**: the only text on it is "Ini halaman Approval".
- The real data on the page is the name and role from `/me`. Notifications and the shared tabs (Presensi, Riwayat, Profil) work.
- At 3.0× the home **overflows by 44 px** on every device (the pie centre label). Text is cut from 1.3× on 320 dp.
- **Important for impact:** since the Manager redesign, every old dashboard widget is **used only by Pengawas** (§7). Changing or removing them cannot affect Pekerja or Manager.

## 2. Current structure

```
DashboardPengawas (Scaffold, no PopScope)
├─ LazyDashboardTabStack
│   0 Beranda  → CustomScrollView
│   │   ├─ DashboardHeader (red SliverAppBar, toolbar 100, profile.jpg, name, "PENGAWAS", bell)
│   │   └─ StaggeredEntranceList
│   │       ├─ DashboardSummaryBackdrop(InspectorSummary)   "Ringkasan Karyawan" 4 × "—"
│   │       ├─ InspectorQuickAccessSection                  Lembur · Dinas · Cuti · Izin (snackbar)
│   │       ├─ AttendanceBreakdownChart                     "Kehadiran Karyawan" empty pie
│   │       └─ InspectorValidationSection                   "Pengajuan Terbaru" empty state
│   1 Presensi → AttendancePage   (shared, redesigned)
│   2 Approval → ApprovalPage     ("Ini halaman Approval")
│   3 Riwayat  → HistoryPage      (shared, redesigned)
│   4 Profil   → ProfilePage      (shared, redesigned)
└─ DashboardNavigationBar(role: pengawas)  Beranda · Presensi · Approval · Riwayat · Profil
```

Unlike Pekerja and Manager, Pengawas has **no Pengajuan tab**, so a pengawas cannot submit their own leave or permit request in the app.

## 3. Component inventory, data source and status

| # | Component | Purpose | Data source | Works? | Data | UI/UX problems | Recommendation |
|---|---|---|---|---|---|---|---|
| 1 | `DashboardHeader` | Greeting, identity, notifications | `UserModel` (`name`/`email`, `role`) | Notifications yes | Name: real. Photo: **dummy** `assets/images/profile.jpg`, ignoring `profilePhoto`. Job and NOPEK not shown. | Fixed 100 dp toolbar, `maxLines: 1` + ellipsis (name cut at 320 dp from 1.3×). Role is UPPERCASE "PENGAWAS". English-style "Selamat Datang," instead of a time greeting. Differs from Pekerja and Manager. | **Replace** with the approved `EmployeeDashboardAppBar` + `EmployeeProfileHero(roleLabel: 'Pengawas')`. |
| 2 | `DashboardSummaryBackdrop` | 80 dp red band behind the first card | — | — | Decoration | Animates with the card (the white-gap issue fixed on Pekerja). | **Replace** with the static band pattern from the Pekerja and Manager homes. |
| 3 | `InspectorSummary` → `DashboardMetricSummary` | "Ringkasan Karyawan": Menunggu validasi, Lembur, Kunjungan dinas, Karyawan cuti & izin | none (`status` is always `empty`) | No | **Placeholder** "—" | Four coloured icon tiles, hard-coded `Color(0xFFFEF3C7)`, raw paddings. Labels ellipsized from 2.0×. "—" read on its own. | **Remove.** |
| 4 | `InspectorQuickAccessSection` (`QuickAccessButton` ×4) | Shortcuts Lembur, Dinas, Cuti, Izin | none | **No**: snackbar only | — | Four controls that look enabled and do nothing (MASTER forbids this). Labels `maxLines: 1` ellipsized ("Lembur" cut on 375/393 at 2.0×). One fixed `Row` of 4, no reflow. | **Remove.** Replace per decision P3. |
| 5 | `AttendanceBreakdownChart` | Team attendance pie: on time, late, absent | none (all counts `null`) | No | **Placeholder** "—" + empty grey circle | Fixed 112×112 box: **3.0× overflow 44 px** (`attendance_breakdown_chart.dart:60`). The pie has no semantics ("karyawan" is read alone). A pie is a poor fit for 3 values. | **Remove.** Documented as backend need (§9). |
| 6 | `InspectorValidationSection` (+ `RequestSummaryCard`, `DashboardRequest`, `DashboardSectionState`, `SectionTitle`) | "Pengajuan Terbaru" list | none (`requests` is always `const []`) | No | Empty state | "Belum ada pengajuan" states that nothing is waiting, which is not known; it is just not connected. The empty-state node is read **twice** (its `Semantics` label plus the merged child texts). The section title is ellipsized at 3.0×. | **Replace** with an honest notice card, like Manager's "Persetujuan tim". |
| 7 | `ApprovalPage` (tab 3) | Approval workspace | none | **No** | Placeholder text "Ini halaman Approval" | A whole tab for one developer string. 20 px raw text style. | Decision **P2**. |
| 8 | `DashboardNavigationBar` (`_pengawasItems`) | Tabs | — | Yes | — | "Approval" is an English label (the other tabs are Indonesian). The tab leads to a placeholder. | Depends on P2. The pengawas list is separate, so editing it does not touch the other roles. |
| 9 | Back behaviour | Android back | — | Partly | — | No `PopScope`: back on any tab leaves the app. Pekerja and Manager return to Beranda first. | Add the same `PopScope` (decision P6). |
| 10 | Presensi / Riwayat / Profil tabs, Notifications | Shared pages | as documented | Yes | as documented | Already redesigned and approved. | Keep unchanged. |

**State handling today:** there is no real loading, error or data state anywhere on Beranda. `DashboardSectionStatus` supports loading and error, but nothing ever passes it.

## 4. UI/UX findings

1. **No useful content.** Everything below the header is "not available", said four times in four wordings ("Nilai akan tampil…", the snackbar, "Grafik akan terisi…", "Belum ada pengajuan").
2. **False or misleading states:** "Belum ada pengajuan" (unknown, not empty), plus four dead shortcuts.
3. **The pengawas's own attendance is missing** on Beranda, although they have a Presensi tab. Pekerja and Manager lead with "Presensi hari ini".
4. **Dummy avatar** (`profile.jpg`), and NOPEK and jabatan are not shown.
5. **Not on the design system:**
   - `AppColors.*` instead of `colorScheme`;
   - raw 16/12/8 spacing and radii 12/16/18/24;
   - 52/36/112 fixed boxes;
   - bold 18 px `SectionTitle`;
   - six tinted colour tiles plus a three-colour chart.
6. **No max width:** cards stretch to 992 dp on a 1024 dp tablet (approved screens: 640).
7. **The Approval tab is a developer placeholder** in production navigation.
8. **Navigation inconsistencies:** the back behaviour differs from the other roles, and "Approval" is English.

## 5. Responsiveness and accessibility (probe; temporary widget test, removed)

Matrix: 320×568, 375×667, 393×852, 430×932, 1024×768 × Android/iOS × 1.0/1.3/2.0/3.0. Android and iOS gave the same results.

| Scale | Overflow | Text cut (ellipsis or clipped) |
|---|---|---|
| 1.0 | none | none |
| 1.3 | none | 320: name |
| 2.0 | none | 320: name, 3 metric labels, "Lembur", "Dinas", "Hadir tepat waktu". 375/393: "Lembur" |
| 3.0 | **44 px, every device** (pie centre) | up to 11 labels: metrics, all 4 shortcuts, legend, "Pengajuan Terbaru" |

- **Touch targets:** all at least 48 dp (bell 48×48, shortcuts 192×101 on 393 dp, nav 160×76).
- **Safe areas:** the SliverAppBar and the nav bar respect the top and bottom insets.
- **Screen reader:**
  - metric labels and "—" are read as separate nodes;
  - the pie centre is read as "karyawan" with no number;
  - the empty state repeats its text;
  - the role is read as "PENGAWAS";
  - the shortcuts are announced as buttons that only produce a snackbar.
- **Already good:** the notification button (tooltip, 48 dp); the shared Presensi, Riwayat and Profil tabs; the nav bar sizes.

## 6. What the backend really offers

- The app only uses `POST /login`, `POST /logout` and `GET /me`. **There is no endpoint for team attendance, validation, overtime or business trips.**
- The database (`Patra.sql`) has the data a pengawas might validate, but none of it is exposed:
  - `absensi.status_koreksi` (`Diajukan` / `Diterima` / `Ditolak`) + `alasan_koreksi`: attendance corrections;
  - `overtimes` (`approver`, `employees` json, date and time): overtime;
  - `kunjungan_dinas` (`status` present/late/absent, destination, purpose): business trips;
  - `attendance_requests` (`status` Pending/Approved/Rejected, `reviewer_id`): leave and permit.
- **Not defined anywhere:** which of these a pengawas validates versus a manager, and which employees belong to a pengawas.

## 7. Shared widgets and impact of change

### Used only by Pengawas (safe to change or remove; no effect on other roles)

After the Manager redesign, all of these are referenced only by `dashboard_pengawas.dart` and its own tests:

`DashboardHeader`, `DashboardSummaryBackdrop`, `AttendanceBreakdownChart`, `DashboardMetricSummary`, `InspectorSummary`, `InspectorQuickAccessSection`, `InspectorValidationSection`, `DashboardSectionState`, `RequestSummaryCard`, `DashboardRequest`, `QuickAccessButton`, `SectionTitle`, `ApprovalPage`, and `_pengawasItems` in the nav bar.

The tests that reference them would need updating if they are removed:
- `dashboard_header_test`;
- `attendance_breakdown_chart_test`;
- `dashboard_section_state_test`;
- `dashboard_metric_summary_test` (Inspector case);
- `role_quick_access_section_test`;
- `dashboard_sample_data_test` (pengawas case);
- `dashboard_navigation_pages_test` (pengawas case);
- `notifications_page_test` (lists `ApprovalPage`).

### Shared with Pekerja and Manager (reuse as-is; do not modify)

| Widget | Used by | Risk if changed | Safe way to use it |
|---|---|---|---|
| `EmployeeDashboardAppBar`, `EmployeeProfileHero` | Pekerja, Manager | Visual change on both approved homes | Use as-is. `roleLabel: 'Pengawas'` already exists (no change). |
| `TodayAttendanceCard` | Pekerja, Manager | Same | Use as-is. |
| `QuickAccessSection` (Absensi, Cuti, Izin, Riwayat) | Pekerja, Manager | Same. Its tiles assume a Pengajuan tab. | Use as-is **only if** Pengawas gets a Pengajuan tab (P2-B). Otherwise build a Pengawas list from the public `QuickActionTile` and `EqualColumns`, without editing the file. |
| `DashboardSectionHeader`, `EmployeeLayout`, `EmployeeTimeFormat` | Pekerja, Manager, Profil | Layout or spacing change everywhere | Use as-is. |
| `TeamApprovalNotice` | Manager | Manager text changes | Do not edit. Use a Pengawas notice (P4). |
| `ManagerHomeView` | Manager | — | Do not reuse directly: its content is manager-specific. |
| `StaggeredEntranceList`, `LazyDashboardTabStack`, `DashboardNavigationBar` (other roles' lists) | all | All dashboards | Use as-is. Edit only `_pengawasItems` if P2 requires it. |
| `AttendancePage`, `HistoryPage`, `ProfilePage`, `SubmissionPage`, `NotificationsPage` | all | Approved screens | Use as-is. |

**No shared widget needs to change** for any of the proposed options.

## 8. Proposed structure (recommended: Option A)

Same pattern as the approved Manager home; only the role-specific section differs.

```
┌ red pinned app bar (compact name on scroll) ─────── [🔔] ┐  EmployeeDashboardAppBar
│ (PT)  Selamat malam,                                     │  EmployeeProfileHero(roleLabel: 'Pengawas')
│       Pengawas Test                                      │  name/job/NOPEK wrap fully
│       Pengawas Lapangan · NOPEK 030                      │  initials or server photo
├──────────────────────────────────────────────────────────┤
│▓▓ static red band ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓│
│ ┌ Presensi hari ini ─────────────────────────────────┐   │  TodayAttendanceCard (as-is)
│ │ … [ Buka Presensi → ]                              │   │
│ └────────────────────────────────────────────────────┘   │
│ Validasi tim                                             │  DashboardSectionHeader
│ ┌ Card ──────────────────────────────────────────────┐   │
│ │ Validasi belum tersedia                            │   │  one semantics node, no icon/button
│ │ Koreksi presensi, lembur, dan kunjungan dinas tim  │   │  (wording follows P5)
│ │ akan tampil di sini setelah fitur validasi         │   │
│ │ terhubung ke server.                               │   │
│ └────────────────────────────────────────────────────┘   │
│ Akses Cepat                                              │  per P3
└──────────────────────────────────────────────────────────┘
max width 640 · gutter · min heights · no ellipsis · only cards animate
```

- **Option B (minimal):** hero + Presensi hari ini + Validasi notice, **without** Akses Cepat. Its shortcuts would repeat the bottom nav. This is the shortest page, but it differs from Pekerja and Manager.
- **Option C (not recommended):** keep the current blocks and only fix overflow and tokens. It keeps the placeholders and dead buttons, which MASTER forbids.

**Behaviour (Option A):**
- Bell → `NotificationsPage`.
- Buka Presensi / Absensi → tab 1.
- Riwayat → tab 3.
- Cuti and Izin → the Pengajuan tab, only if P2-B is chosen.
- The notice is not interactive.
- Android back returns to Beranda first (P6).

**Future states** (once a validation API exists, same as Manager):
- loading: progress + "Memuat validasi…";
- error: message + "Coba lagi" (at least 48 dp);
- empty: "Tidak ada data yang menunggu validasi.";
- data: count + up to 3 rows + "Lihat semua". Accept and reject happen only on a detail page, with confirmation.

## 9. Keep, change, remove

| Keep | Change | Remove (after redesign; P7) |
|---|---|---|
| Presensi, Riwayat, Profil tabs; notifications; logout; `LazyDashboardTabStack` | Beranda → new `PengawasHomeView` (Option A/B); back behaviour (P6); Approval tab (P2); `_pengawasItems` only if P2 needs it | `InspectorSummary`, `InspectorQuickAccessSection`, `InspectorValidationSection`, `DashboardHeader`, `DashboardSummaryBackdrop`, `AttendanceBreakdownChart`, `DashboardMetricSummary`, `DashboardSectionState`, `RequestSummaryCard`, `DashboardRequest`, `QuickAccessButton`, `SectionTitle` (+ their tests); `ApprovalPage` if P2-B or P2-C |

Expected new files: `lib/features/dashboard/widgets/pengawas/pengawas_home_view.dart`, `pengawas_validation_notice.dart`, and `test/features/dashboard/views/pengawas_dashboard_test.dart` (same matrix as Manager).

## 10. Backend needs (documented only)

1. **Role scope.** Which items a pengawas validates (attendance corrections, overtime, business trips, leave and permit) versus a manager, and which employees belong to a pengawas.
2. `GET` pending items for that scope, for example `absensi` where `status_koreksi = Diajukan`, pending `overtimes`, and `kunjungan_dinas`. Fields: id, employee name, NOPEK, type, date, reason.
3. `POST` accept or reject, with notes.
4. Optional: today's team attendance counts (present, late, absent), shown as plain numbers, not a pie.

## 11. Decisions needed

| # | Question | Options | Recommendation |
|---|---|---|---|
| **P1** | Home structure | A: hero + Presensi + Validasi notice + Akses Cepat · B: same without Akses Cepat · C: keep the current blocks | **A** (consistent with Pekerja and Manager) |
| **P2** | Tab 3 "Approval" (placeholder) | A: keep the tab, replace the text with an honest notice page "Validasi belum tersedia" · B: replace it with **Pengajuan** (`SubmissionPage`), like Manager, so a pengawas can submit their own requests; validation stays as the home notice · C: remove the tab (4 tabs) | **B** if a pengawas should be able to submit their own leave or permit (business decision). Otherwise **C**. A keeps a tab with no function. |
| **P3** | Akses Cepat | With P2-B: reuse `QuickAccessSection` as-is (Absensi, Cuti, Izin, Riwayat). With P2-A/C: Absensi + Riwayat built from `QuickActionTile`, or omit. | Follows P2 |
| **P4** | Notice widget | New `PengawasValidationNotice` (no shared change) · or generalize `TeamApprovalNotice` with parameters (touches a Manager file, output unchanged) | **New widget** (no change to Manager) |
| **P5** | Wording | "Validasi tim" / "Validasi belum tersedia" + which items are named (koreksi presensi, lembur, kunjungan dinas, cuti/izin) | "Validasi tim". Name the items once the backend scope (§10.1) is known; until then use the neutral "Pengajuan tim yang perlu divalidasi akan tampil di sini…" |
| **P6** | Android back | Add `PopScope` (back returns to Beranda first), like Pekerja and Manager | Yes |
| **P7** | Delete the Pengawas-only legacy widgets (§9) and their test cases after the redesign | Yes / keep for later | Yes. Nothing else uses them. |
| **P8** | Home view code | New `PengawasHomeView` (a third copy of the home skeleton) · or extract a shared home scaffold used by all three roles (a refactor of the approved Pekerja and Manager homes) | **New view now**. Do the refactor later as a separate approved task. |
| **P9** | Test fix found during this audit | `manager_dashboard_test.dart`'s `_expectTouchTargets` reads `rootPipelineOwner`, whose semantics root is `null`, so the 48 dp check never ran. A corrected probe shows Manager and Pekerja targets do meet 48 dp. Fix the helper to use `renderViews.first.owner` (test-only change). | Yes, together with the Pengawas test |
