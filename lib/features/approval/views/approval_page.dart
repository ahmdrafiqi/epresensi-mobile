import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/approval/data/approval_service.dart';
import 'package:e_presensimobile/features/approval/models/approval_request.dart';
import 'package:e_presensimobile/features/approval/widgets/approval_request_card.dart';
import 'package:e_presensimobile/features/approval/widgets/decision_sheet.dart';
import 'package:e_presensimobile/features/attendance/widgets/attendance_steps_card.dart';
import 'package:e_presensimobile/features/auth/presentation/sign_in_again.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:e_presensimobile/features/notifications/widgets/notification_header_button.dart';
import 'package:e_presensimobile/features/requests/data/request_attachment_service.dart';
import 'package:e_presensimobile/features/requests/widgets/request_type_selector.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:e_presensimobile/shared/widgets/app_page_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Leave and permit requests to approve or reject: the "Validasi" tab of the
/// pengawas, and "Persetujuan" opened from the manager home.
class ApprovalPage extends StatefulWidget {
  final String title;

  /// Employee number of the signed-in user, who cannot decide on their own
  /// requests.
  final String? nopek;

  /// Shows a back button when opened as its own screen.
  final bool showBackButton;
  final ApprovalService? service;
  final RequestAttachmentService? attachmentService;

  const ApprovalPage({
    super.key,
    this.title = 'Validasi',
    this.nopek,
    this.showBackButton = false,
    this.service,
    this.attachmentService,
  });

  @override
  State<ApprovalPage> createState() => _ApprovalPageState();
}

class _ApprovalPageState extends State<ApprovalPage> {
  static const _waiting = 'Menunggu';
  static const _decided = 'Selesai';

  late final ApprovalService _service = widget.service ?? ApiApprovalService();

  /// Null until loaded.
  List<ApprovalRequest>? _items;
  ApiException? _loadError;
  String _filter = _waiting;

  /// Request whose decision is being sent.
  int? _busyId;

  /// Last failed decision.
  (int, String)? _decisionError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final items = await _service.getAll();
      if (mounted) setState(() => _items = items);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _items = null;
        _loadError = error;
      });
    }
  }

  Future<void> _refresh() async {
    if (_busyId != null) return;
    setState(() => _decisionError = null);
    await _load();
  }

  Future<void> _decide(ApprovalRequest item, bool approve) async {
    if (_busyId != null) return;
    final note = await showDecisionSheet(
      context,
      request: item,
      approve: approve,
    );
    if (note == null || !mounted || _busyId != null) return;

    setState(() {
      _busyId = item.id;
      _decisionError = null;
    });
    ApiException? failure;
    try {
      await _service.decide(item.id, approve: approve, note: note);
    } on ApiException catch (error) {
      failure = error;
    }
    if (!mounted) return;
    // Always show what the server recorded: the answer may have been lost, or
    // somebody else may have decided first.
    await _load();
    if (!mounted) return;
    setState(() => _busyId = null);

    final wanted = approve ? ApprovalStatus.approved : ApprovalStatus.rejected;
    final recorded = _items
        ?.where((other) => other.id == item.id)
        .firstOrNull
        ?.status;
    final lostAnswer = failure?.kind == ApiErrorKind.noAnswer;
    if (failure == null || (lostAnswer && recorded == wanted)) {
      HapticFeedback.mediumImpact();
      _showMessage(
        'Pengajuan ${item.employeeName} ${wanted.label.toLowerCase()}.',
      );
    } else if (recorded != null && recorded != ApprovalStatus.pending) {
      _showMessage(
        'Pengajuan ${item.employeeName} sudah '
        '${recorded.label.toLowerCase()} sebelumnya.',
      );
    } else if (_items != null && recorded == null) {
      _showMessage('Pengajuan ${item.employeeName} sudah tidak ada di server.');
    } else {
      setState(() => _decisionError = (item.id, failure!.message));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Waiting: earliest start first. Decided: latest first.
  List<ApprovalRequest> get _visible {
    final waiting = _filter == _waiting;
    final items = [
      for (final item in _items ?? const <ApprovalRequest>[])
        if ((item.status == ApprovalStatus.pending) == waiting) item,
    ];
    items.sort((a, b) {
      final order = a.request.from.compareTo(b.request.from);
      return waiting ? order : -order;
    });
    return items;
  }

  Widget _constrained(Widget child, {double top = 0}) {
    final gutter = EmployeeLayout.gutter(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: EmployeeLayout.maxContentWidth,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(gutter, top, gutter, 0),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _visible;

    return RefreshIndicator(
      onRefresh: _refresh,
      edgeOffset: MediaQuery.paddingOf(context).top + kToolbarHeight,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          AppPageHeader(
            key: const ValueKey('validation-header'),
            title: widget.title,
            leadingWidth: widget.showBackButton ? 56 : null,
            leading: widget.showBackButton
                ? IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    tooltip: MaterialLocalizations.of(context)
                        .backButtonTooltip,
                    icon: const Icon(Icons.arrow_back),
                  )
                : null,
            actions: const [
              Padding(
                padding: EdgeInsetsDirectional.only(end: AppSpacing.lg),
                child: NotificationHeaderButton(),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: _constrained(
              top: AppSpacing.sm,
              RequestTypeSelector(
                label: 'Tampilkan pengajuan',
                isRequired: false,
                types: const [_waiting, _decided],
                selected: _filter,
                onChanged: (value) => setState(() => _filter = value),
              ),
            ),
          ),
          if (_items == null || items.isEmpty)
            SliverToBoxAdapter(
              child: _constrained(top: AppSpacing.lg, _buildNotice()),
            )
          else
            SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return _constrained(
                  top: index == 0 ? AppSpacing.lg : AppSpacing.md,
                  ApprovalRequestCard(
                    key: ValueKey(item.id),
                    item: item,
                    isOwn: item.nopek.isNotEmpty && item.nopek == widget.nopek,
                    isBusy: _busyId == item.id,
                    attachmentService: widget.attachmentService,
                    error: _decisionError?.$1 == item.id
                        ? _decisionError!.$2
                        : null,
                    onDecide: _busyId == null
                        ? (approve) => _decide(item, approve)
                        : null,
                  ),
                );
              },
            ),
          // Clears the floating navigation bar.
          SliverToBoxAdapter(
            child: SizedBox(
              height: AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
            ),
          ),
        ],
      ),
    );
  }

  /// Loading, error or empty.
  Widget _buildNotice() {
    final theme = Theme.of(context);
    final error = _loadError;
    if (error != null) {
      final signedOut = error.kind == ApiErrorKind.signedOut;
      return AttendanceInlineMessage(
        message: error.message,
        tone: AttendanceMessageTone.error,
        actions: [
          TextButton.icon(
            onPressed: signedOut ? () => signInAgain(context) : _refresh,
            icon: Icon(signedOut ? Icons.login_rounded : Icons.refresh_rounded),
            label: Text(signedOut ? 'Login ulang' : 'Coba lagi'),
          ),
        ],
      );
    }
    final text = _items == null
        ? 'Memuat pengajuan…'
        : _filter == _waiting
        ? 'Tidak ada pengajuan yang menunggu keputusan.'
        : 'Belum ada pengajuan yang selesai diputuskan.';
    return Card(
      semanticContainer: false,
      child: Padding(
        padding: AppSpacing.card,
        child: Semantics(
          liveRegion: true,
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
