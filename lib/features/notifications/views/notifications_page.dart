import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/features/notifications/models/notification_item.dart';
import 'package:e_presensimobile/shared/widgets/app_backdrop.dart';
import 'package:e_presensimobile/shared/widgets/app_page_header.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';

enum NotificationLoadState {
  loading,
  loaded,
  error,

  /// There is no notification API yet. Not the same as "no notifications".
  unavailable,
}

class NotificationsPage extends StatefulWidget {
  final List<NotificationItem> notifications;
  final NotificationLoadState loadState;
  final VoidCallback? onRetry;

  const NotificationsPage({
    super.key,
    this.notifications = const [],
    this.loadState = NotificationLoadState.loaded,
    this.onRetry,
  });

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  late List<NotificationItem> _notifications;

  @override
  void initState() {
    super.initState();
    _notifications = List.of(widget.notifications);
  }

  @override
  void didUpdateWidget(covariant NotificationsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.notifications, widget.notifications)) {
      _notifications = List.of(widget.notifications);
    }
  }

  int get _unreadCount => _notifications.where((item) => !item.isRead).length;

  void _markAsRead(String id) {
    setState(() {
      _notifications = _notifications
          .map((item) => item.id == id ? item.copyWith(isRead: true) : item)
          .toList();
    });
  }

  void _markAllAsRead() {
    setState(() {
      _notifications = _notifications
          .map((item) => item.copyWith(isRead: true))
          .toList();
    });
  }

  void _delete(String id) {
    setState(() {
      _notifications.removeWhere((item) => item.id == id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppBackdrop(
        child: CustomScrollView(
          slivers: [
            AppPageHeader(
              title: 'Notifikasi',
              leadingWidth: 56,
              leading: IconButton(
                onPressed: () => Navigator.maybePop(context),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                icon: const Icon(Icons.arrow_back),
              ),
            ),
            if (widget.loadState == NotificationLoadState.loading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: StaggeredEntranceList(
                    children: [
                      _NotificationStatus(
                        icon: null,
                        title: 'Memuat notifikasi',
                        message: 'Mohon tunggu sebentar.',
                        isLoading: true,
                      ),
                    ],
                  ),
                ),
              )
            else if (widget.loadState == NotificationLoadState.error)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: StaggeredEntranceList(
                    children: [
                      _NotificationStatus(
                        icon: Icons.error_outline,
                        title: 'Notifikasi gagal dimuat',
                        message: 'Periksa koneksi, lalu coba lagi.',
                        onRetry: widget.onRetry,
                      ),
                    ],
                  ),
                ),
              )
            else if (widget.loadState == NotificationLoadState.unavailable)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: StaggeredEntranceList(
                    children: [
                      _NotificationStatus(
                        icon: Icons.notifications_off_outlined,
                        title: 'Notifikasi belum tersedia',
                        message:
                            'Fitur ini belum terhubung ke server. Periksa '
                            'status presensi dan pengajuan di halamannya '
                            'masing-masing.',
                      ),
                    ],
                  ),
                ),
              )
            else if (_notifications.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: StaggeredEntranceList(
                    children: [
                      _NotificationStatus(
                        icon: Icons.notifications_none_outlined,
                        title: 'Belum ada notifikasi',
                        message: 'Notifikasi terkait presensi dan pengajuan akan muncul di sini.',
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              SliverToBoxAdapter(
                child: StaggeredEntranceList(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _unreadCount == 0
                                  ? 'Semua sudah dibaca'
                                  : '$_unreadCount belum dibaca',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: AppColors.textMuted),
                            ),
                          ),
                          if (_unreadCount > 0)
                            TextButton(
                              onPressed: _markAllAsRead,
                              child: const Text('Tandai semua dibaca'),
                            ),
                        ],
                      ),
                    ),
                    for (var index = 0; index < _notifications.length; index++)
                      Column(
                        children: [
                          _NotificationListItem(
                            notification: _notifications[index],
                            onTap: _notifications[index].isRead
                                ? null
                                : () => _markAsRead(_notifications[index].id),
                            onMarkAsRead: _notifications[index].isRead
                                ? null
                                : () => _markAsRead(_notifications[index].id),
                            onDelete: () => _delete(_notifications[index].id),
                          ),
                          if (index < _notifications.length - 1)
                            const Divider(
                              height: 1,
                              indent: 64,
                              endIndent: 16,
                              color: AppColors.border,
                            ),
                        ],
                      ),
                  ],
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ],
        ),
      ),
    );
  }
}

class _NotificationListItem extends StatelessWidget {
  final NotificationItem notification;
  final VoidCallback? onTap;
  final VoidCallback? onMarkAsRead;
  final VoidCallback onDelete;

  const _NotificationListItem({
    required this.notification,
    required this.onTap,
    required this.onMarkAsRead,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final style = _categoryStyle(notification.category);
    final titleStyle = Theme.of(context).textTheme.titleSmall?.copyWith(
      color: AppColors.ink,
      fontWeight: notification.isRead ? FontWeight.w500 : FontWeight.w700,
    );

    return Material(
      color: notification.isRead ? AppColors.transparent : AppColors.card,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(style.icon, color: style.color, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notification.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: titleStyle,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.textMuted, height: 1.35),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${_categoryLabel(notification.category)} · '
                      '${_formatNotificationTime(notification.createdAt)}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              if (!notification.isRead)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Semantics(
                    label: 'Belum dibaca',
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: SizedBox(width: 8, height: 8),
                    ),
                  ),
                ),
              PopupMenuButton<_NotificationAction>(
                tooltip: 'Tindakan notifikasi',
                onSelected: (action) {
                  if (action == _NotificationAction.markAsRead) {
                    onMarkAsRead?.call();
                  } else {
                    onDelete();
                  }
                },
                itemBuilder: (context) => [
                  if (onMarkAsRead != null)
                    const PopupMenuItem(
                      value: _NotificationAction.markAsRead,
                      child: Text('Tandai sudah dibaca'),
                    ),
                  const PopupMenuItem(
                    value: _NotificationAction.delete,
                    child: Text('Hapus'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationStatus extends StatelessWidget {
  final IconData? icon;
  final String title;
  final String message;
  final bool isLoading;
  final VoidCallback? onRetry;

  const _NotificationStatus({
    required this.icon,
    required this.title,
    required this.message,
    this.isLoading = false,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading)
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.primary,
                ),
              )
            else
              Icon(icon, color: AppColors.textMuted, size: 36),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textMuted),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
                style: TextButton.styleFrom(foregroundColor: AppColors.ink),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NotificationCategoryStyle {
  final IconData icon;
  final Color color;

  const _NotificationCategoryStyle(this.icon, this.color);
}

_NotificationCategoryStyle _categoryStyle(NotificationCategory category) {
  return switch (category) {
    NotificationCategory.attendance => const _NotificationCategoryStyle(
      Icons.fact_check_outlined,
      AppColors.primary,
    ),
    NotificationCategory.request => const _NotificationCategoryStyle(
      Icons.assignment_outlined,
      AppColors.statusInfo,
    ),
    NotificationCategory.system => const _NotificationCategoryStyle(
      Icons.campaign_outlined,
      AppColors.ink,
    ),
  };
}

String _categoryLabel(NotificationCategory category) {
  return switch (category) {
    NotificationCategory.attendance => 'Presensi',
    NotificationCategory.request => 'Pengajuan',
    NotificationCategory.system => 'Informasi',
  };
}

String _formatNotificationTime(DateTime createdAt) {
  final difference = DateTime.now().difference(createdAt);
  if (difference.isNegative || difference.inMinutes == 0) {
    return 'Baru saja';
  }
  if (difference.inMinutes < 60) {
    return '${difference.inMinutes} menit yang lalu';
  }
  if (difference.inHours < 24) {
    return '${difference.inHours} jam yang lalu';
  }
  if (difference.inDays < 7) {
    return '${difference.inDays} hari yang lalu';
  }

  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${createdAt.day} ${months[createdAt.month - 1]} ${createdAt.year}';
}

enum _NotificationAction { markAsRead, delete }
