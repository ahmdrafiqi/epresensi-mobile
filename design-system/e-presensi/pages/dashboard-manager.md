# Dashboard Manager (Beranda, role `manager`) — page overrides

> **Status: IMPLEMENTED** (D1–D5 approved). §7 is documented only and waits for backend support.
> Read with `../MASTER.md`. Rules here override MASTER for this screen only.
> Code: `lib/features/dashboard/widgets/manager/` (`manager_home_view.dart`, `lib/features/approval/widgets/approval_shortcut.dart`), wired in `lib/features/dashboard/views/dashboard_manager.dart`.
> **Update 2026-12-19:** the notice card below was replaced by `ApprovalShortcut` ("Buka persetujuan"), which pushes `ApprovalPage`. See `persetujuan.md`; it overrides the notice rules here.
> Scope: the manager **Beranda** tab only. Dashboard Pekerja, Dashboard Pengawas and the other tabs stay as they are.

## 1. Facts from the code (before the redesign)

### Structure

- `DashboardManager` is a `Scaffold`. It holds a `LazyDashboardTabStack` with 5 tabs and a `DashboardNavigationBar` using the manager items.
  - The tabs are Beranda, Presensi, Pengajuan, Riwayat and Profil. Presensi, Pengajuan, Riwayat and Profil are the same pages the pekerja uses, and they are already redesigned.
- Beranda is a `CustomScrollView` with these slivers:
  1. `DashboardHeader`, a red `SliverAppBar` (toolbar 100 dp). It contains:
     - a "Selamat Datang," eyebrow;
     - the name, falling back to the email;
     - the role in UPPERCASE;
     - the asset avatar `profile.jpg`;
     - a notification button.
  2. `StaggeredEntranceList` with:
     - `DashboardSummaryBackdrop(ManagerSummary())`, an 80 dp red band behind the summary card;
     - `ManagerQuickAccessSection()`;
     - `AttendanceBreakdownChart()`;
     - `ManagerApprovalSection()`.

### What is shown, and where it comes from

| Block | Content | Data source |
|---|---|---|
| Header | name/email, `MANAGER`, cartoon `profile.jpg` | `UserModel` (session). The photo is **dummy**: `user.profilePhoto` is ignored. |
| Ringkasan Karyawan | Menunggu validasi, Lembur, Kunjungan dinas, Karyawan cuti & izin: every value "—", plus "Nilai akan tampil setelah data API tersedia." | none (hard-coded `empty`) |
| Akses Cepat | "Approval Cuti", "Approval Izin" | none: both only show the snackbar "Approval belum terhubung ke server." |
| Kehadiran Karyawan | an empty grey pie, total "—", three legend rows "—", "Grafik akan terisi setelah data API tersedia." | none |
| Daftar Menunggu Persetujuan | empty state "Tidak ada pengajuan menunggu" | none: `requests` is always `const []` |

### API, model and service

- The app knows only three endpoints: `POST /login`, `POST /logout` and `GET /me` (`app_router.dart`). **No endpoint exists for team data, approvals, or team attendance and requests.**
- `UserModel` has: id, name, email, role, profilePhoto, phoneNumber, nopek and position.
- `DashboardRequest` is a UI-only model (name, subtitle, type, date, badge). Nothing produces it.
- The backend database (`Patra.sql`) does contain data a manager could use. Nothing exposes it to the app yet:
  - `attendance_requests`: `status` Pending/Approved/Rejected, `reviewer_id`, `reviewer_notes`, date range, type, reason;
  - `overtimes` and `kunjungan_dinas`;
  - `absensi`.
- `users.role` is free text. `karyawan` has **no manager / team link**, so "my team" is not defined anywhere. The backend must decide that first.

### Shared components

| Component | Used by | Manager-only? |
|---|---|---|
| `DashboardHeader` | Manager, Pengawas | no |
| `DashboardSummaryBackdrop` | Manager, Pengawas | no |
| `AttendanceBreakdownChart` | Manager, Pengawas | no |
| `DashboardMetricSummary`, `DashboardSectionState`, `RequestSummaryCard`, `DashboardRequest`, `QuickAccessButton`, `SectionTitle` | Manager + Pengawas widgets | no |
| `ManagerSummary`, `ManagerQuickAccessSection`, `ManagerApprovalSection` | Manager only (plus 2 widget tests) | yes |
| `DashboardNavigationBar` | all roles; `_managerItems` is its own list | the list is manager-only |
| `EmployeeDashboardAppBar`, `EmployeeProfileHero`, `TodayAttendanceCard`, `QuickAccessSection`, `EmployeeLayout`, `DashboardSectionHeader` | Pekerja (approved redesign) | no |

### States

There is no loading, error or data state on Beranda. Every section is permanently "empty", and none of them can receive data.

### Probe results (temporary widget test, removed afterwards)

| Screen | 1.0× | 2.0× | 3.0× |
|---|---|---|---|
| 320×568 | OK | **8 labels cut with an ellipsis**: name, 3 metric labels, both approval buttons, a legend label, the section title | **RenderFlex overflow 44 px**, plus 10 labels cut |
| 393×852 | OK | the section title is cut | **RenderFlex overflow 44 px**, plus 7 labels cut |

The 3.0× overflow (the one already noted in MASTER) is the **pie centre label**: the "—" and "karyawan" Column inside a fixed 112×112 box (`attendance_breakdown_chart.dart:60`). Truncation comes from `maxLines: 1/2` plus ellipsis in the metric items, `QuickAccessButton`, `SectionTitle` and `AppPageHeader`.

## 2. Audit findings

### Content and honesty (most important)

1. **The whole home screen is placeholder.** A manager sees four "—" tiles, an empty chart with "—" counts, two buttons that do nothing but a snackbar, and an empty list. There is nothing they can act on.
2. **The empty list is misleading.** "Tidak ada pengajuan menunggu" claims there is nothing to approve. In fact the list is not connected, and the database may hold Pending requests. This is worse than a placeholder, because it states something false.
3. **Two controls do nothing:** "Approval Cuti" and "Approval Izin" look enabled and only show "belum terhubung". MASTER forbids this. The approved Pengajuan and Profil removed the same pattern.
4. **The same thing is said four times.** Summary, chart, approval buttons and list all say "not available", in four different wordings.
5. **The cartoon `profile.jpg`** is shown as the manager's photo, even though `/me` gives `profilePhoto`. That is dummy data.
6. **The manager is also an employee.** They have Presensi, Pengajuan and Riwayat tabs, but Beranda shows nothing about their own attendance. The approved Pekerja home leads with "Presensi hari ini".

### Visual and design system

7. The code is not on tokens:
   - raw paddings 16/12/8;
   - radius 16 and 12;
   - fixed sizes 36/112/80/100;
   - `AppColors.*` instead of `colorScheme`;
   - hard-coded `Color(0xFFFEF3C7)`;
   - bold `titleMedium` section titles.

   The approved screens use theme `Card`, `DashboardSectionHeader`, `AppSpacing` and `EmployeeLayout`.
8. **Icon noise:** four coloured tinted icon tiles (amber, blue, orange, red), two more tinted tiles, a three-colour pie and info icons. MASTER says to use icons only where they carry meaning, and to keep colour for status.
9. The header differs from the approved Pekerja home. Pekerja has a pinned red bar with a compact title on scroll, a hero with greeting, name and job, initials or server photo, and a red band behind the first card. The manager header has a 100 dp fixed toolbar and an UPPERCASE role.
10. **No max content width:** on a tablet the cards stretch to 1024 dp. Approved screens use 640.
11. Nav bar: the manager "Pengajuan" tab uses the `analytics` icon, while Pekerja uses `assignment` for the same page.

### Accessibility

12. Labels are truncated from 2.0× and the layout overflows at 3.0× (see the probe). MASTER requires no truncation of essential text up to 3.0×.
13. Each metric is read as separate "Menunggu validasi", "—" nodes. "—" has no spoken meaning.
14. The pie has no semantics. The empty grey circle tells a screen-reader user nothing.
15. `DashboardHeader`'s UPPERCASE role is read letter by letter on some readers.

## 3. Redesign proposal

### Principle

Beranda shows **what the manager can use today, and states honestly what is not available yet**, in one place. When the team API arrives, the "Tim" section fills in without changing the layout.

### Keep, move, remove

| Item | Decision |
|---|---|
| Greeting, name, job details, notification button | **Keep**, using the approved Pekerja header (`EmployeeDashboardAppBar` + `EmployeeProfileHero`): server photo or initials, wraps, compact title on scroll. |
| Own attendance today | **Add** `TodayAttendanceCard`, reused as-is. Its "Buka Presensi" button opens the Presensi tab. It works today. |
| Akses Cepat | **Replace** "Approval Cuti/Izin" (not working) with the approved `QuickAccessSection`: Absensi, Cuti, Izin, Riwayat. Every tile opens a real tab. |
| Ringkasan Karyawan (4 "—" tiles) | **Remove.** No data, and it repeats the "not available" message. |
| Kehadiran Karyawan pie | **Remove.** No data. A pie is also a poor fit for 3 values on a phone. Documented for later (§7). |
| Daftar Menunggu Persetujuan | **Replace** with one honest "Persetujuan tim" notice card (below). It must not say "tidak ada pengajuan". |
| `profile.jpg` | **Not used** on the manager home any more. The asset itself is kept, because Pengawas still uses it. |
| Nav "Pengajuan" icon | **Decision D4:** use `assignment`, the same as Pekerja. |

### Layout (phone, 1.0×)

```
┌ red pinned app bar ──────────────── [🔔] ┐  compact name fades in on scroll
│ (MT)  Selamat pagi,                       │  EmployeeProfileHero (initials or server photo)
│       Manager Test                        │  name titleLarge, wraps
│       Manager                             │  job details; fallback = role label (D3)
├───────────────────────────────────────────┤
│▓▓▓▓ red band (static, not animated) ▓▓▓▓▓│
│ ┌ Presensi hari ini ────────────────────┐ │  TodayAttendanceCard (unchanged)
│ │ Sabtu, 6 Desember 2026      08.42     │ │
│ │ Status: belum tersedia …              │ │
│ │ [          Buka Presensi        → ]   │ │  FilledButton, min 52
│ └───────────────────────────────────────┘ │
│                                           │
│ Persetujuan tim                           │  DashboardSectionHeader
│ ┌ Card ─────────────────────────────────┐ │
│ │ Persetujuan belum tersedia            │ │  titleSmall
│ │ Pengajuan cuti, izin, dan lembur tim  │ │  bodyMedium, onSurfaceVariant
│ │ akan tampil di sini setelah fitur     │ │
│ │ persetujuan terhubung ke server.      │ │
│ └───────────────────────────────────────┘ │  no icon, no button
│                                           │
│ Akses Cepat                               │  QuickAccessSection (approved)
│ [Absensi] [Cuti] [Izin] [Riwayat]         │  wraps to 2×2 / 1 column when text grows
│                                           │
│ (Ringkasan Kehadiran: see D2)             │
└───────────────────────────────────────────┘
```

Section order and reason:
1. **Presensi hari ini.** This is the manager's daily task, and the same as Pekerja.
2. **Persetujuan tim.** This is the manager's role-specific area. It sits high so it is where they will look once it works.
3. **Akses Cepat.**

All sections sit inside `EmployeeLayout.maxContentWidth` (640) with the gutter. The red band stays still, and only the cards animate (same fix as Pekerja).

### Behaviour

| Control | Action |
|---|---|
| 🔔 Notifikasi | Opens `NotificationsPage` (unchanged, same as Pekerja). |
| Buka Presensi | Switches to tab 1 (Presensi). |
| Absensi | Tab 1 (Presensi). |
| Cuti / Izin | Tab 2 (Pengajuan). Same as Pekerja; it does not preselect the type. |
| Riwayat | Tab 3 (Riwayat). |
| Persetujuan tim card | **Not interactive.** Plain text, read as one node. |

The Approval Cuti/Izin buttons and the "Lihat Semua" link are removed, so no control is left that only shows a snackbar.

### States

| State | Today | After a team-approval API exists (§7) |
|---|---|---|
| Not connected | The notice card above. | — |
| Loading | — | Card with an adaptive progress indicator + "Memuat persetujuan…", `liveRegion`. |
| Error | — | "Persetujuan gagal dimuat. Periksa koneksi, lalu coba lagi." + "Coba lagi" TextButton (min 48). |
| Empty | — | "Tidak ada pengajuan yang menunggu persetujuan." This sentence becomes true only once the data is real. |
| Data | — | Count "N menunggu" + up to 3 rows (name, type, date range) + "Lihat semua" to an approval page. Approve/reject happen only on the detail page, with confirmation. |

The Presensi hari ini card and Akses Cepat keep their approved states.

### Responsive and text scaling

- Same rules as the approved Pekerja home:
  - `EmployeeLayout.gutter`, max width 640;
  - min heights, never fixed;
  - text wraps (no `maxLines` + ellipsis on essential text);
  - `QuickAccessSection` reflows by text-adjusted width.
- The notice card is plain wrapping text, so it cannot overflow.
- Removing the 112 dp pie removes the 3.0× overflow at its source.
- Safe areas: the app bar handles the top inset, and the Scaffold nav bar handles the bottom (3-button and gesture).

### Accessibility

- Reading order: app bar (notification) → hero ("Selamat pagi, Manager Test, Manager") → Presensi hari ini → "Persetujuan tim" header → notice (one node: "Persetujuan belum tersedia. Pengajuan cuti, …") → Akses Cepat tiles.
- No "—" values are read. Every touch target is at least 48 dp. There are no decorative icons in the new card.

## 4. Decisions needed

| # | Question | Recommendation |
|---|---|---|
| D1 | Approve the structure: Presensi hari ini → Persetujuan tim (notice) → Akses Cepat; remove the summary tiles, pie, approval buttons and approval list. | Yes |
| D2 | Should the Manager home also show the approved personal "Ringkasan Kehadiran" (4 tiles: Rasio kehadiran, Sisa cuti tahunan, Lembur, Absensi terakhir; all "belum tersedia" today)? | **No** for now. It adds a second "not available" block and pushes Akses Cepat down. Add it when the attendance summary API exists. |
| D3 | `EmployeeProfileHero.jobDetails` falls back to the text "Pekerja" when position and NOPEK are empty. That is wrong for a manager. | Add an optional `roleLabel` parameter (default `'Pekerja'`), so Pekerja output stays identical. This touches one file of the Pekerja home, compatibly. The alternative is a separate manager hero, which duplicates the widget. |
| D4 | Manager nav "Pengajuan" icon `analytics` → `assignment` (`_managerItems` only, in the shared nav bar file). | Yes |
| D5 | Delete the manager-only widgets that become unused (`manager_summary.dart`, `ManagerQuickAccessSection` / `ManagerApprovalSection` in `manager_approval_section.dart`), and their test cases. The shared ones (`DashboardHeader`, backdrop, chart, metric summary, request card) stay for Pengawas. | Yes. Otherwise they are dead code. |

## 5. Files (expected)

| File | Change |
|---|---|
| `lib/features/dashboard/widgets/manager/manager_home_view.dart` | **new**: the Beranda tab (structure of `EmployeeHomeView`: pinned bar, hero, static red band, staggered cards) |
| `lib/features/dashboard/widgets/manager/team_approval_notice.dart` | **new**: the "Persetujuan tim" card |
| `lib/features/dashboard/views/dashboard_manager.dart` | `_buildHomePage` → `ManagerHomeView(onOpenAttendance/Requests/History → setState index)`; logout unchanged |
| `lib/features/dashboard/widgets/employee/employee_dashboard_header.dart` | D3 only: optional `roleLabel` |
| `lib/features/dashboard/widgets/dashboard_navigation_bar.dart` | D4 only: one icon pair in `_managerItems` |
| `manager_summary.dart`, `manager_approval_section.dart` (manager parts) | D5: removed |
| tests | new `test/features/dashboard/views/manager_dashboard_test.dart`; adjust `dashboard_metric_summary_test.dart` and `role_quick_access_section_test.dart` (drop the manager cases only); `dashboard_navigation_pages_test.dart` if its manager Beranda text changes |
| `MASTER.md` | update the 3.0× note for the manager home |

Not changed: Dashboard Pekerja / Pengawas views, `DashboardHeader`, `AttendanceBreakdownChart`, `DashboardSummaryBackdrop`, API, models, `AuthService`, logout logic and localization.

## 6. Test plan

- **Widget tests (manager home):**
  - hero shows the name, job details and role fallback "Manager";
  - initials, or the server photo;
  - no `profile.jpg`, no "—", no "Approval Cuti/Izin", no "Tidak ada pengajuan menunggu";
  - the notice is one semantics node;
  - every Akses Cepat tile and Buka Presensi switch to the right tab (through `DashboardManager`);
  - notification opens `NotificationsPage`;
  - the red band is not animated.
- **Layout matrix:**
  - 7 devices (iPhone SE, 15 Pro, 15 Pro Max, Android 320, 3-button, gesture, tablet landscape);
  - Android/iOS;
  - 1.0 / 1.3 / 2.0 / 3.0;
  - checks: no exceptions, no clipped text (intrinsic-height check), width ≤ 640, safe areas, all targets ≥ 48.
- **Semantics:** reading order as in §3.
- **Regression:**
  - Pekerja tests unchanged and passing, which proves D3 keeps the Pekerja output identical;
  - Pengawas home still renders (it still uses the old widgets);
  - nav bar test for the manager icon.
- **Android Emulator** (manager@test.com), 1.0 and 2.0:
  - layout, scroll and compact title;
  - every shortcut;
  - TalkBack order.
- **iOS:** widget tests only (no Mac).
- `flutter analyze` and the full suite. The C: drive must have free space first: the last full run failed with "not enough space on the disk".

## 7. Needs backend (documented only)

For the "Persetujuan tim" section to show real data, the backend needs:

1. **A definition of the manager's team.** Today `karyawan` has no manager link, so it is a policy question: all employees, a unit, or explicit assignments.
2. `GET` pending requests for that team. Source: `attendance_requests` where `status = Pending`, possibly also `overtimes` and `kunjungan_dinas`. Fields: id, employee name, NOPEK, type, date_from/date_to, reason, created_at.
3. `POST` approve / reject with `reviewer_notes`. This sets `reviewer_id`.
4. Optional: a team attendance summary for today (present, late, absent), to bring back a "Kehadiran tim" block as plain numbers. Not a pie.

## 8. Implementation notes

- **Decisions D1–D5** are all implemented:
  - D3: `EmployeeProfileHero.roleLabel` defaults to `'Pekerja'`, so the Pekerja output is unchanged.
  - D4: only `_managerItems` changed.
  - D5: `manager_summary.dart` and `manager_approval_section.dart` are deleted, together with their test cases.
- **Back navigation:** `DashboardManager` now has the same back behaviour as Pekerja. From another tab, Android back returns to Beranda first.
- **Shared-component fixes (approved).** Both also apply to the Pekerja home.
  - `EmployeeProfileHero` no longer cuts the name and job details at 2 lines; they wrap fully.
  - `TodayAttendanceCard`'s "Buka Presensi" uses a minimum height (52 dp) instead of a fixed `SizedBox(height: 52)`. It is unchanged at 1.0×.
  - Regression tests are in `employee_dashboard_test.dart` and `manager_dashboard_test.dart`, and were mutation-checked.
- **Validation:** no overflow or clipped text on any device in the matrix (7 devices × Android/iOS × 1.0 / 1.3 / 2.0 / 3.0).
