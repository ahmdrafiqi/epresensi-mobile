import 'dart:typed_data';

import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:e_presensimobile/features/notifications/widgets/notification_header_button.dart';
import 'package:e_presensimobile/features/requests/widgets/request_attachment_section.dart';
import 'package:e_presensimobile/features/requests/widgets/request_date_field.dart';
import 'package:e_presensimobile/features/requests/widgets/request_form_parts.dart';
import 'package:e_presensimobile/features/requests/widgets/request_type_selector.dart';
import 'package:e_presensimobile/shared/widgets/adaptive_date_picker.dart';
import 'package:e_presensimobile/shared/widgets/adaptive_dialog.dart';
import 'package:e_presensimobile/shared/widgets/app_page_header.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

typedef SubmissionAttachmentPicker = Future<PlatformFile?> Function();

/// Pengajuan tab (pekerja and manager): Cuti / Izin request form.
///
/// There is no request endpoint yet. A valid form shows an inline notice that
/// the service is unavailable and keeps every input; nothing is sent or
/// simulated. Spec: `design-system/e-presensi/pages/pengajuan.md`.
class SubmissionPage extends StatefulWidget {
  final SubmissionAttachmentPicker? pickAttachment;

  /// Device clock for the earliest selectable date; injectable for tests.
  final DateTime Function() now;

  const SubmissionPage({
    super.key,
    this.pickAttachment,
    this.now = DateTime.now,
  });

  static const notConnectedMessage =
      'Pengajuan belum dapat dikirim karena layanan pengajuan belum '
      'tersedia. Isian Anda tetap ada di formulir.';

  @override
  State<SubmissionPage> createState() => _SubmissionPageState();
}

class _SubmissionPageState extends State<SubmissionPage> {
  static const _attachmentLimit = 5 * 1024 * 1024;
  static const _submissionTypes = ['Cuti', 'Izin'];
  static const _reasonMaxLength = 250;
  static const _tooLargeMessage = 'Ukuran file maksimal 5 MB.';

  final _formKey = GlobalKey<FormState>();
  final _typeKey = GlobalKey<FormFieldState<void>>();
  final _startKey = GlobalKey<FormFieldState<void>>();
  final _endKey = GlobalKey<FormFieldState<void>>();
  final _reasonKey = GlobalKey<FormFieldState<String>>();
  final _typeFocus = FocusNode(debugLabel: 'type');
  final _startFocus = FocusNode(debugLabel: 'start');
  final _endFocus = FocusNode(debugLabel: 'end');
  final _reasonFocus = FocusNode(debugLabel: 'reason');
  final _reasonController = TextEditingController();

  String? _submissionType;
  DateTime? _startDate;
  DateTime? _endDate;
  PlatformFile? _attachment;
  String? _attachmentError;
  bool _showNotConnected = false;

  @override
  void dispose() {
    _typeFocus.dispose();
    _startFocus.dispose();
    _endFocus.dispose();
    _reasonFocus.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  bool get _isDirty =>
      _submissionType != null ||
      _startDate != null ||
      _endDate != null ||
      _reasonController.text.isNotEmpty ||
      _attachment != null ||
      _attachmentError != null ||
      _showNotConnected;

  /// Inclusive calendar days; computed in UTC so DST never shifts it.
  int? get _durationInDays {
    final start = _startDate;
    final end = _endDate;
    if (start == null || end == null || end.isBefore(start)) return null;
    final days = DateTime.utc(
      end.year,
      end.month,
      end.day,
    ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
    return days + 1;
  }

  /// Re-checks a field only after it has shown an error, so messages clear
  /// as soon as the user fixes them (validation stays on submit otherwise).
  void _recheck(GlobalKey<FormFieldState<Object?>> key) {
    final field = key.currentState;
    if (field != null && field.hasError) field.validate();
  }

  void _onEdited() {
    if (_showNotConnected) _showNotConnected = false;
  }

  void _selectType(String type) {
    setState(() {
      _submissionType = type;
      _onEdited();
    });
    _recheck(_typeKey);
  }

  Future<void> _selectDate({required bool isStartDate}) async {
    final today = DateUtils.dateOnly(widget.now());
    final firstDate = isStartDate ? today : (_startDate ?? today);
    final selectedDate = await pickDate(
      context,
      initialDate: isStartDate ? _startDate : _endDate,
      firstDate: firstDate,
      lastDate: DateTime(2100),
      helpText: isStartDate ? 'Tanggal mulai' : 'Tanggal selesai',
    );

    if (!mounted || selectedDate == null) return;

    setState(() {
      if (isStartDate) {
        _startDate = selectedDate;
        if (_endDate != null && _endDate!.isBefore(selectedDate)) {
          _endDate = null;
        }
      } else {
        _endDate = selectedDate;
      }
      _onEdited();
    });
    _recheck(_startKey);
    _recheck(_endKey);
  }

  Future<void> _selectAttachment() async {
    setState(() => _attachmentError = null);
    try {
      PlatformFile? file;
      if (widget.pickAttachment != null) {
        file = await widget.pickAttachment!();
      } else {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
          withReadStream: true,
        );
        if (result != null && result.files.isNotEmpty) {
          file = result.files.first;
        }
      }

      if (!mounted || file == null) return;
      if (file.size > _attachmentLimit) {
        setState(() => _attachmentError = _tooLargeMessage);
        return;
      }

      if (file.bytes == null && file.readStream != null) {
        final bytes = BytesBuilder(copy: false);
        var bytesRead = 0;
        await for (final chunk in file.readStream!) {
          bytesRead += chunk.length;
          if (bytesRead > _attachmentLimit) {
            if (mounted) setState(() => _attachmentError = _tooLargeMessage);
            return;
          }
          bytes.add(chunk);
        }
        if (!mounted) return;
        file = PlatformFile(
          name: file.name,
          size: file.size,
          path: file.path,
          bytes: bytes.takeBytes(),
        );
      }

      if (!mounted) return;
      setState(() {
        _attachment = file;
        _onEdited();
      });
    } on PlatformException {
      if (!mounted) return;
      setState(
        () => _attachmentError =
            'Tidak dapat membuka pemilih file. Silakan coba lagi.',
      );
    }
  }

  void _removeAttachment() {
    setState(() {
      _attachment = null;
      _attachmentError = null;
      _onEdited();
    });
  }

  /// Preview is offered for images only; there is no in-app PDF viewer.
  VoidCallback? _previewAction(PlatformFile? file) {
    if (file == null || file.bytes == null) return null;
    final extension = file.extension?.toLowerCase();
    if (extension != 'jpg' && extension != 'jpeg' && extension != 'png') {
      return null;
    }
    return () => _showImagePreview(file.name, file.bytes!);
  }

  void _showImagePreview(String name, Uint8List bytes) {
    showAdaptiveDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        void close() => Navigator.of(dialogContext).pop();
        final maxHeight = MediaQuery.sizeOf(dialogContext).height * 0.4;
        return AlertDialog.adaptive(
          title: Text(name),
          content: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: ClipRRect(
                borderRadius: AppRadius.control,
                child: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                  semanticLabel: 'Pratinjau lampiran $name',
                ),
              ),
            ),
          ),
          actions: [
            if (isCupertinoPlatform(dialogContext))
              CupertinoDialogAction(
                isDefaultAction: true,
                onPressed: close,
                child: const Text('Tutup'),
              )
            else
              TextButton(onPressed: close, child: const Text('Tutup')),
          ],
        );
      },
    );
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final isValid = _formKey.currentState?.validate() ?? false;
    setState(() => _showNotConnected = isValid);
    if (!isValid) await _revealFirstInvalid();
  }

  /// Scrolls to and focuses the first field with an error.
  Future<void> _revealFirstInvalid() async {
    final fields = <(GlobalKey<FormFieldState<Object?>>, FocusNode)>[
      (_typeKey, _typeFocus),
      (_startKey, _startFocus),
      (_endKey, _endFocus),
      (_reasonKey, _reasonFocus),
    ];
    for (final (key, focus) in fields) {
      final state = key.currentState;
      if (state == null || !state.hasError) continue;
      final fieldContext = key.currentContext;
      if (fieldContext != null) {
        await Scrollable.ensureVisible(
          fieldContext,
          alignment: 0.1,
          duration: AppDurations.medium,
          curve: Curves.easeOutCubic,
        );
      }
      if (mounted) focus.requestFocus();
      return;
    }
  }

  Future<void> _clearForm() async {
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Kosongkan formulir?',
      message:
          'Jenis, tanggal, alasan, dan lampiran yang sudah diisi akan '
          'dihapus.',
      confirmLabel: 'Kosongkan',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    _formKey.currentState?.reset();
    _reasonController.clear();
    setState(() {
      _submissionType = null;
      _startDate = null;
      _endDate = null;
      _attachment = null;
      _attachmentError = null;
      _showNotConnected = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final gutter = EmployeeLayout.gutter(context);

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        const AppPageHeader(
          title: 'Pengajuan',
          centerTitle: true,
          actions: [
            Padding(
              padding: EdgeInsetsDirectional.only(end: AppSpacing.sm),
              child: NotificationHeaderButton(),
            ),
          ],
        ),
        SliverToBoxAdapter(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: EmployeeLayout.maxContentWidth,
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  gutter,
                  AppSpacing.lg,
                  gutter,
                  AppSpacing.xxl,
                ),
                child: Form(
                  key: _formKey,
                  child: StaggeredEntranceList(
                    spacingAfter: const [
                      AppSpacing.section,
                      AppSpacing.section,
                      AppSpacing.section,
                      AppSpacing.section,
                    ],
                    children: [
                      _buildTypeField(),
                      _buildDateFields(context),
                      _buildReasonField(),
                      RequestAttachmentSection(
                        attachment: _attachment,
                        errorText: _attachmentError,
                        onPick: _selectAttachment,
                        onRemove: _removeAttachment,
                        onView: _previewAction(_attachment),
                      ),
                      _buildActions(context),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTypeField() {
    return FormField<void>(
      key: _typeKey,
      validator: (_) =>
          _submissionType == null ? 'Pilih jenis pengajuan.' : null,
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const RequestFieldLabel('Jenis pengajuan', required: true),
          RequestTypeSelector(
            types: _submissionTypes,
            selected: _submissionType,
            onChanged: _selectType,
            focusNode: _typeFocus,
            errorText: field.errorText,
          ),
          if (field.errorText != null) RequestFieldError(field.errorText!),
        ],
      ),
    );
  }

  Widget _buildDateFields(BuildContext context) {
    final duration = _durationInDays;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormField<void>(
          key: _startKey,
          validator: (_) => _startDate == null ? 'Pilih tanggal mulai.' : null,
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const RequestFieldLabel('Tanggal mulai', required: true),
              RequestDateField(
                label: 'Tanggal mulai',
                value: _startDate,
                focusNode: _startFocus,
                errorText: field.errorText,
                onTap: () => _selectDate(isStartDate: true),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        FormField<void>(
          key: _endKey,
          validator: (_) {
            if (_endDate == null) return 'Pilih tanggal selesai.';
            if (_startDate != null && _endDate!.isBefore(_startDate!)) {
              return 'Tanggal tidak valid.';
            }
            return null;
          },
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const RequestFieldLabel('Tanggal selesai', required: true),
              RequestDateField(
                label: 'Tanggal selesai',
                value: _endDate,
                focusNode: _endFocus,
                errorText: field.errorText,
                onTap: () => _selectDate(isStartDate: false),
              ),
            ],
          ),
        ),
        if (duration != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            liveRegion: true,
            child: Text(
              'Durasi $duration hari kalender',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildReasonField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const RequestFieldLabel('Alasan', required: true),
        Semantics(
          label: 'Alasan, wajib diisi',
          child: TextFormField(
            key: _reasonKey,
            controller: _reasonController,
            focusNode: _reasonFocus,
            minLines: 3,
            maxLines: 6,
            maxLength: _reasonMaxLength,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            onTapOutside: (_) => _reasonFocus.unfocus(),
            decoration: const InputDecoration(
              hintText: 'Tuliskan alasan pengajuan',
              // Never truncate the message at large text sizes.
              errorMaxLines: 10,
            ),
            onChanged: (_) => setState(_onEdited),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Tuliskan alasan pengajuan.'
                : null,
          ),
        ),
      ],
    );
  }

  Widget _buildActions(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RequestButtonBox(
          minHeight: AppSizes.buttonHeightLarge,
          child: FilledButton(
            onPressed: _submit,
            child: const Text('Kirim pengajuan', textAlign: TextAlign.center),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        RequestButtonBox(
          child: TextButton(
            onPressed: _isDirty ? _clearForm : null,
            style: TextButton.styleFrom(
              foregroundColor: colorScheme.onSurfaceVariant,
            ),
            child: const Text(
              'Kosongkan formulir',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        if (_showNotConnected) ...[
          const SizedBox(height: AppSpacing.md),
          Semantics(
            container: true,
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: AppSizes.iconMd,
                    color: colorScheme.secondary,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    SubmissionPage.notConnectedMessage,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.secondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
