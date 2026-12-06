# Profil (Profile) — page overrides

> **Status: IMPLEMENTED.** The features in §7 are documented only and wait for backend support.
> Read with `../MASTER.md`. Rules here override MASTER for this screen only.
> Code: `lib/features/profile/presentation/screen/profile_page.dart` plus
> `lib/features/profile/widgets/` (avatar, identity card, info section). Profil tab for all three roles.

## 1. Facts from the code

- **Data:** `UserModel` passed in by the dashboard. It comes from login, or from `/me` while the splash screen restores the session.
  - Fields: `name`, `email` and `role` are required; `profilePhoto`, `phoneNumber`, `nopek` and `position` are optional (an empty string becomes `null`).
  - Role values: `pekerja` (legacy `karyawan` is mapped to it), `manager`, `pengawas`.
- The page **does not call any API**. There is no public method that refreshes the user after the splash screen, so the page has no loading or error state of its own.
- **Logout** is `_logout` in each dashboard. It calls `AuthService.logout()`, which tells the server and always clears the local session, then goes to Login.
  - A server warning appears as a snackbar after navigation. A local failure shows a snackbar and keeps the user signed in.
  - Double taps are ignored (`_isLoggingOut`), but the Profil page never sees that flag.
- **No endpoint exists** for editing the profile, uploading a photo, changing the password, login history, help, privacy policy or app info.

## 2. Current problems (audit)

| # | Problem |
|---|---|
| 1 | Six controls do nothing except open "… belum tersedia di aplikasi": the photo edit button, Ubah Password, Riwayat Login, Pusat Bantuan, Tentang Aplikasi and Kebijakan Privasi. MASTER forbids a control that looks enabled but does nothing. |
| 2 | With no photo, the page shows `assets/images/profile.jpg`, a cartoon character that is not the user. That is dummy data. |
| 3 | Logout has no confirmation (MASTER: destructive actions are confirmed) and no busy state on the page. |
| 4 | Name, email and jabatan are cut to 2 lines with an ellipsis: email from 1.3× on 320 dp, name from 2.0×, jabatan at 3.0×. |
| 5 | Screen readers hear each label and value as separate items ("Email" … "budi@…"), and "AKUN & APLIKASI" letter by letter. Role is announced twice. |
| 6 | The title is English ("Profile") while the tab is "Profil". |
| 7 | Not on tokens: local shadows, `fontSize: 11/13/14`, radii 8/12/16/20/24, an 80 dp red backdrop, the avatar's shadow, and an icon in a tinted box on every row. The approved screens use theme Cards with borders and no shadow. |
| 8 | Role is shown twice (the pill and the "Peran Akun" row). Empty values are italic. |
| 9 | No max content width, so lines stretch to 1024 dp on tablets. |

## 3. Layout

```
AppPageHeader "Profil" (centered, notification button)
┌ max width 640, gutter padding ─────────────────┐
│ ┌ Card ──────────────────────────────────────┐ │
│ │ (MR)  Muhammad Rizky Pratama Wijaya        │ │  avatar 64 dp (`AppSizes.avatarLg`), name titleLarge (wraps)
│ │       Pekerja                              │ │  role, bodyMedium muted
│ └────────────────────────────────────────────┘ │
│                                                │
│ Informasi akun                                 │  DashboardSectionHeader
│ ┌ Card ──────────────────────────────────────┐ │
│ │ Email                                      │ │  label: bodySmall, muted
│ │ muhammad.rizky.pratama@pertamina.example…  │ │  value: bodyLarge, wraps fully
│ ├────────────────────────────────────────────┤ │
│ │ Nomor HP                                   │ │
│ │ Belum tersedia                             │ │  muted, not italic
│ ├────────────────────────────────────────────┤ │
│ │ NOPEK                                      │ │
│ │ 19283746                                   │ │
│ ├────────────────────────────────────────────┤ │
│ │ Jabatan                                    │ │
│ │ Operator Produksi Kilang                   │ │
│ └────────────────────────────────────────────┘ │
│                                                │
│ [         Keluar         ]                     │  FilledButton (theme primary, like "Kirim pengajuan"), full width, min 52
└────────────────────────────────────────────────┘
```

- No red backdrop, shadow, photo edit badge or per-row icons. The only icon is the one on the destructive button.
- The account menus are **removed** until each has a working destination (see §7).
- Avatar:
  - shows the network photo if `profilePhoto` is an http(s) URL;
  - otherwise, or if the photo fails to load, shows initials on a surface circle, the same as the approved employee dashboard header;
  - it is decorative and excluded from semantics. The bundled `profile.jpg` is not used.
- Role label: `pekerja` → "Pekerja", `manager` → "Manager", `pengawas` → "Pengawas". Any other value is capitalized as it is today.
- Name fallback: the email, the same as the dashboard header. Today the page falls back to "Pengguna", which is wrong but unreachable, because `fromJson` rejects an empty name.

## 4. Interaction

| Element | Behavior |
|---|---|
| Notification button | Unchanged: opens Notifikasi. |
| Identity and info rows | Read-only. No tap target and no chevron. |
| Keluar | Opens `showAppConfirmDialog`: title "Keluar dari akun?", message "Anda perlu masuk kembali untuk menggunakan aplikasi.", confirm "Keluar" (destructive), cancel "Batal". It is a Cupertino alert on iOS (not dismissed by tapping outside) and an M3 dialog on Android. |
| Confirmed | Calls the dashboard's existing `onLogout` and waits for it. The button is disabled and shows a 20 dp adaptive progress indicator with "Sedang keluar…". |
| Logout fails (local) | The dashboard's existing snackbar appears and the button becomes enabled again. |
| Logout succeeds | Unchanged: navigation to Login, with a server-warning snackbar if one was returned. |

Technical note: `ProfilePage.onLogout` changes from `VoidCallback` to `FutureOr<void> Function()`, so the page can wait for the result. The dashboards already pass `Future<void> _logout()`, and tests pass `() {}`; both still compile, so **no dashboard file changes**.

## 5. States

| State | When | UI |
|---|---|---|
| Normal | Always (the data is already in memory) | As in §3. |
| Optional field empty | `phoneNumber`, `nopek` or `position` is null | Value "Belum tersedia" in muted color; screen reader: "Nomor HP, belum tersedia". |
| Photo missing or failed | `profilePhoto` null, not http(s), or load error | Initials avatar. |
| Logging out | After confirming | Busy button as in §4. Everything else stays readable. |

Loading, empty and error states for the profile itself do not exist until a profile-refresh API is used (§7).

## 6. Roles

The layout is identical for pekerja, manager and pengawas. Only the role label differs. Nothing is hidden or added per role.

## 7. Not built (needs backend); do not show menus for these

| Feature | Needs |
|---|---|
| Ubah foto profil | Upload endpoint, size and type rules, crop UI; `image_picker` already exists |
| Ubah data profil | Update endpoint and which fields are editable |
| Ubah password | Endpoint, password rules, re-authentication |
| Riwayat login | List endpoint |
| Refresh profil (pull-to-refresh) | A public `AuthService` method that calls `/me` again |
| Tentang aplikasi | App version source (`package_info_plus` or a build define) and the content |
| Pusat bantuan / Kebijakan privasi | Real URLs or content, plus `url_launcher` |

When one becomes available, add it as a row in an "Akun" or "Aplikasi" Card (a `ListTile` with a chevron, at least 56 dp) above Keluar.

## 8. Accessibility

- Reading order: header → identity ("Muhammad Rizky Pratama Wijaya, Pekerja") → "Informasi akun" (header) → one node per row ("Email, muhammad…") → Keluar.
- No truncation at any text scale. Long emails break inside the word instead of being cut off.
- Keluar is at least 52 dp (the primary-button height), with a minimum (not fixed) height. Initials stay inside the circle, clamped to 1.2× like the dashboard; they are decorative.

## 9. Validation (done)

- **Widget tests:**
  - 7 device profiles × Android/iOS × 1.0 / 1.3 / 2.0 / 3.0, using a long name, email and jabatan;
  - checks: no exceptions, no clipping or ellipsis, touch targets, width ≤ 640, end of page reachable.
- **Behavior tests:**
  - all optional fields empty → "Belum tersedia";
  - initials fallback, including after a network error;
  - role labels for all roles;
  - no "belum tersedia di aplikasi" menus remain;
  - logout: cancel does not call `onLogout`; confirm calls it once; the button is busy, then enabled again if it fails; Material and Cupertino dialogs.
- **Semantics:** one node per row, the section header, and the order above.
- **Existing tests:** `profile_page_test.dart` is rewritten. `dashboard_navigation_pages_test` only changes the text it looks for on the Profil tab: it looks for "Ubah Password" today and will look for "Informasi akun". `notifications_page_test` should pass unchanged.
- **Android Emulator** at 1.0 / 2.0 for pekerja: confirm and cancel logout against the real server. iOS Simulator is pending (needs a Mac).
