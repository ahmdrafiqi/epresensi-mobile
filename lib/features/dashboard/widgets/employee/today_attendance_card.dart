import 'dart:async';

import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/attendance/data/attendance_service.dart';
import 'package:e_presensimobile/features/attendance/models/attendance_today.dart';
import 'package:e_presensimobile/features/attendance/widgets/attendance_status_parts.dart';
import 'package:e_presensimobile/features/auth/presentation/sign_in_again.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_time_format.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';

/// "Presensi hari ini" card: today's date, the device clock, the attendance
/// status and the screen's single primary action.
///
/// The status is loaded from the server, again each time Beranda is opened and
/// when the date changes.
class TodayAttendanceCard extends StatefulWidget {
  final VoidCallback onOpenAttendance;

  /// Employee number of the signed-in user.
  final String? nopek;
  final AttendanceService? service;

  /// Clock source; injectable for tests.
  final DateTime Function() now;

  const TodayAttendanceCard({
    super.key,
    required this.onOpenAttendance,
    required this.nopek,
    this.service,
    this.now = DateTime.now,
  });

  @override
  State<TodayAttendanceCard> createState() => _TodayAttendanceCardState();
}

class _TodayAttendanceCardState extends State<TodayAttendanceCard> {
  Timer? _timer;
  late DateTime _now;

  late final AttendanceService _service =
      widget.service ?? ApiAttendanceService(nopek: widget.nopek);

  /// Both null while loading.
  AttendanceToday? _today;
  ApiException? _error;

  /// Latest request; older answers are ignored.
  int _request = 0;

  bool _isInitialized = false;
  int? _activationToken;

  @override
  void initState() {
    super.initState();
    _now = widget.now();
    _scheduleNextMinute();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = StaggeredTabActivationScope.maybeOf(context);
    if (!_isInitialized || token != _activationToken) _load();
    _isInitialized = true;
    _activationToken = token;
  }

  /// The loaded status stays visible while it is loaded again.
  Future<void> _load() async {
    final request = ++_request;
    setState(() => _error = null);
    AttendanceToday? today;
    ApiException? error;
    try {
      today = await _service.getToday();
    } on ApiException catch (failure) {
      error = failure;
    }
    if (!mounted || request != _request) return;
    setState(() {
      _today = today;
      _error = error;
    });
  }

  void _onMinute() {
    final previous = _now;
    setState(() => _now = widget.now());
    if (_now.day != previous.day) {
      // Yesterday's status must not be shown as today's.
      _today = null;
      _load();
    }
  }

  void _scheduleNextMinute() {
    final secondsLeft = 60 - _now.second;
    _timer = Timer(Duration(seconds: secondsLeft), () {
      if (!mounted) return;
      _onMinute();
      _scheduleNextMinute();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final colorScheme = theme.colorScheme;
    const tabular = [FontFeature.tabularFigures()];
    final today = _today;
    final error = _error;
    final status = error != null
        ? AttendanceDayStatus.unavailable
        : today == null
        ? AttendanceDayStatus.loading
        : AttendanceDayStatus.of(today);

    // Not a semantics container, so loose text is not hoisted ahead of the
    // card's header in screen-reader order.
    return Card(
      semanticContainer: false,
      child: Padding(
        padding: AppSpacing.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Presensi hari ini',
                      style: textTheme.titleSmall?.copyWith(
                        color: colorScheme.secondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    EmployeeTimeFormat.longDate(_now),
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    EmployeeTimeFormat.clock(_now),
                    semanticsLabel: 'Pukul ${EmployeeTimeFormat.clock(_now)}',
                    style: textTheme.headlineLarge?.copyWith(
                      color: colorScheme.secondary,
                      fontFeatures: tabular,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AttendanceStatusPill(status: status),
            ),
            if (error != null) ..._buildError(error),
            const SizedBox(height: AppSpacing.lg),
            AttendanceCheckTimes(
              checkIn: today?.checkIn,
              checkOut: today?.checkOut,
            ),
            const SizedBox(height: AppSpacing.lg),
            // Minimum (not fixed) height: the label wraps at large text sizes.
            ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.buttonHeightLarge,
              ),
              child: FilledButton.icon(
                onPressed: widget.onOpenAttendance,
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('Buka Presensi', textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildError(ApiException error) {
    final theme = Theme.of(context);
    final signedOut = error.kind == ApiErrorKind.signedOut;
    return [
      const SizedBox(height: AppSpacing.sm),
      Text(
        error.message,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      // A refusal (e.g. no NOPEK) does not change by asking again.
      if (error.kind != ApiErrorKind.refused)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: signedOut ? () => signInAgain(context) : _load,
            icon: Icon(signedOut ? Icons.login_rounded : Icons.refresh_rounded),
            label: Text(signedOut ? 'Login ulang' : 'Coba lagi'),
          ),
        ),
    ];
  }
}
