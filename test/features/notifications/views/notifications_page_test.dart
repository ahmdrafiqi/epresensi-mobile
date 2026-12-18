import 'package:e_presensimobile/features/approval/views/approval_page.dart';
import 'package:e_presensimobile/features/attendance/views/attendance_page.dart';
import 'package:e_presensimobile/features/history/views/history_page.dart';
import 'package:e_presensimobile/features/notifications/models/notification_item.dart';
import 'package:e_presensimobile/features/notifications/views/notifications_page.dart';
import 'package:e_presensimobile/features/notifications/widgets/notification_header_button.dart';
import 'package:e_presensimobile/features/profile/presentation/screen/profile_page.dart';
import 'package:e_presensimobile/features/requests/views/submission_page.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:e_presensimobile/shared/widgets/app_page_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _user = UserModel(
  id: 1,
  email: 'pekerja@example.com',
  name: 'Pekerja',
  role: 'pekerja',
);

NotificationItem _notification({
  required String id,
  required String title,
  bool isRead = false,
}) {
  return NotificationItem(
    id: id,
    title: title,
    message: 'Informasi singkat untuk pengguna.',
    createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
    category: NotificationCategory.attendance,
    isRead: isRead,
  );
}

void main() {
  testWidgets('empty state appears without fabricated notifications', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: NotificationsPage()));

    expect(find.text('Notifikasi'), findsOneWidget);
    expect(
      tester.widget<SliverAppBar>(find.byType(SliverAppBar)).backgroundColor,
      Colors.transparent,
    );
    expect(find.text('Belum ada notifikasi'), findsOneWidget);
    expect(find.text('Informasi singkat untuk pengguna.'), findsNothing);
  });

  testWidgets('not connected: says so instead of "no notifications"', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: NotificationHeaderButton())),
    );
    await tester.tap(find.byTooltip('Notifikasi'));
    await tester.pumpAndSettle();
    expect(find.text('Notifikasi belum tersedia'), findsOneWidget);
    expect(find.text('Belum ada notifikasi'), findsNothing);
    expect(find.text('Coba lagi'), findsNothing);
  });

  testWidgets(
    'non-dashboard pages left-align title and show notification icon',
    (tester) async {
      final pages = <Widget>[
        ProfilePage(user: _user, onLogout: () {}),
        const AttendancePage(),
        const SubmissionPage(),
        const HistoryPage(),
        const ApprovalPage(),
      ];

      for (final page in pages) {
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: page)));

        final header = tester.widget<AppPageHeader>(find.byType(AppPageHeader));
        expect(header.centerTitle, isFalse);
        expect(header.leading, isNull);
        expect(header.actions, hasLength(1));
        expect(find.byType(NotificationHeaderButton), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      await tester.pumpWidget(const MaterialApp(home: NotificationsPage()));
      final notificationsHeader = tester.widget<AppPageHeader>(
        find.byType(AppPageHeader),
      );
      expect(notificationsHeader.centerTitle, isFalse);
      expect(notificationsHeader.leading, isA<IconButton>());
      expect(
        tester.widget<IconButton>(find.byType(IconButton)).icon,
        isA<Icon>(),
      );
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    },
  );

  testWidgets('shows notification details and read status', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: NotificationsPage(
          notifications: [
            _notification(id: 'unread', title: 'Presensi tercatat'),
            _notification(
              id: 'read',
              title: 'Pengajuan disetujui',
              isRead: true,
            ),
          ],
        ),
      ),
    );

    expect(find.text('1 belum dibaca'), findsOneWidget);
    expect(find.text('Presensi tercatat'), findsOneWidget);
    expect(find.text('Informasi singkat untuk pengguna.'), findsNWidgets(2));
    expect(find.text('Presensi · 5 menit yang lalu'), findsNWidgets(2));
    expect(
      tester.widget<Text>(find.text('Presensi tercatat')).style?.fontWeight,
      FontWeight.w700,
    );
    expect(
      tester.widget<Text>(find.text('Pengajuan disetujui')).style?.fontWeight,
      FontWeight.w500,
    );
  });

  testWidgets('single notification can be marked as read', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: NotificationsPage(
          notifications: [
            _notification(id: 'unread', title: 'Presensi tercatat'),
          ],
        ),
      ),
    );

    await tester.tap(find.byTooltip('Tindakan notifikasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tandai sudah dibaca'));
    await tester.pumpAndSettle();

    expect(find.text('Semua sudah dibaca'), findsOneWidget);
    expect(find.text('Tandai semua dibaca'), findsNothing);
  });

  testWidgets('all notifications can be marked as read', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: NotificationsPage(
          notifications: [
            _notification(id: 'one', title: 'Notifikasi satu'),
            _notification(id: 'two', title: 'Notifikasi dua'),
          ],
        ),
      ),
    );

    await tester.tap(find.text('Tandai semua dibaca'));
    await tester.pumpAndSettle();

    expect(find.text('Semua sudah dibaca'), findsOneWidget);
  });

  testWidgets('notification can be deleted from the visible list', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: NotificationsPage(
          notifications: [_notification(id: 'one', title: 'Notifikasi satu')],
        ),
      ),
    );

    await tester.tap(find.byTooltip('Tindakan notifikasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Notifikasi satu'), findsNothing);
    expect(find.text('Belum ada notifikasi'), findsOneWidget);
  });

  testWidgets('loading and error states are shown', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: NotificationsPage(loadState: NotificationLoadState.loading),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    var retryCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: NotificationsPage(
          loadState: NotificationLoadState.error,
          onRetry: () => retryCount++,
        ),
      ),
    );
    expect(find.text('Notifikasi gagal dimuat'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    expect(retryCount, 1);
  });

  testWidgets('notification layout fits a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: NotificationsPage(
          notifications: [_notification(id: 'one', title: 'Presensi tercatat')],
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Presensi tercatat'), findsOneWidget);
  });
}
