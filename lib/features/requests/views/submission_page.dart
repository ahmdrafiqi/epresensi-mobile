import 'dart:math' as math;
import 'dart:typed_data';

import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/features/notifications/widgets/notification_header_button.dart';
import 'package:e_presensimobile/shared/widgets/app_page_header.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

typedef SubmissionAttachmentPicker = Future<PlatformFile?> Function();

class SubmissionPage extends StatefulWidget {
  final SubmissionAttachmentPicker? pickAttachment;

  const SubmissionPage({super.key, this.pickAttachment});

  @override
  State<SubmissionPage> createState() => _SubmissionPageState();
}

class _SubmissionPageState extends State<SubmissionPage> {
  static const _attachmentLimit = 5 * 1024 * 1024;
  static const _submissionTypes = ['Cuti', 'Izin'];

  final _formKey = GlobalKey<FormState>();
  final _startDateController = TextEditingController();
  final _endDateController = TextEditingController();
  final _reasonController = TextEditingController();

  String? _submissionType;
  DateTime? _startDate;
  DateTime? _endDate;
  PlatformFile? _attachment;
  int _formVersion = 0;

  @override
  void dispose() {
    _startDateController.dispose();
    _endDateController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _selectDate({required bool isStartDate}) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final firstDate = isStartDate ? today : (_startDate ?? today);
    final currentDate = isStartDate ? _startDate : _endDate;
    final theme = Theme.of(context);
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: currentDate ?? firstDate,
      firstDate: firstDate,
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(
        data: theme.copyWith(
          datePickerTheme: DatePickerThemeData(
            backgroundColor: AppColors.card,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            headerBackgroundColor: AppColors.primaryRed,
            headerForegroundColor: AppColors.whitePrimary,
            headerHeadlineStyle: theme.textTheme.headlineMedium?.copyWith(
              color: AppColors.whitePrimary,
              fontWeight: FontWeight.w700,
            ),
            headerHelpStyle: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.whitePrimary,
            ),
            weekdayStyle: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
            dayStyle: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.primaryNavy,
            ),
            dayForegroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return AppColors.whitePrimary;
              }
              if (states.contains(WidgetState.disabled)) {
                return AppColors.whiteDisabled;
              }
              return AppColors.primaryNavy;
            }),
            dayBackgroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? AppColors.primaryRed
                  : null,
            ),
            todayForegroundColor: const WidgetStatePropertyAll(
              AppColors.primaryRed,
            ),
            todayBorder: const BorderSide(color: AppColors.primaryRed),
            yearStyle: theme.textTheme.bodyMedium,
            yearForegroundColor: WidgetStateProperty.resolveWith((states) {
              return states.contains(WidgetState.selected)
                  ? AppColors.whitePrimary
                  : AppColors.primaryNavy;
            }),
            yearBackgroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? AppColors.primaryRed
                  : null,
            ),
            rangeSelectionBackgroundColor: AppColors.historyRedSoft,
            dividerColor: AppColors.border,
            cancelButtonStyle: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
            ),
            confirmButtonStyle: TextButton.styleFrom(
              foregroundColor: AppColors.primaryRed,
            ),
          ),
        ),
        child: child!,
      ),
    );

    if (!mounted || selectedDate == null) return;

    setState(() {
      if (isStartDate) {
        _startDate = selectedDate;
        _startDateController.text = _formatDate(selectedDate);
        if (_endDate != null && _endDate!.isBefore(selectedDate)) {
          _endDate = null;
          _endDateController.clear();
        }
      } else {
        _endDate = selectedDate;
        _endDateController.text = _formatDate(selectedDate);
      }
    });
  }

  Future<void> _selectAttachment() async {
    try {
      PlatformFile? file;
      if (widget.pickAttachment != null) {
        file = await widget.pickAttachment!();
      } else {
        final result = await FilePicker.pickFiles(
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
        _showMessage('Ukuran file maksimal 5 MB.');
        return;
      }

      if (file.bytes == null && file.readStream != null) {
        final bytes = BytesBuilder(copy: false);
        var bytesRead = 0;
        await for (final chunk in file.readStream!) {
          bytesRead += chunk.length;
          if (bytesRead > _attachmentLimit) {
            _showMessage('Ukuran file maksimal 5 MB.');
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
      setState(() => _attachment = file);
    } on PlatformException {
      if (!mounted) return;
      _showMessage('Tidak dapat membuka pemilih file. Silakan coba lagi.');
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _showMessage('Pengajuan belum terhubung ke server.');
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _reasonController.clear();
    _startDateController.clear();
    _endDateController.clear();
    setState(() {
      _submissionType = null;
      _startDate = null;
      _endDate = null;
      _attachment = null;
      _formVersion++;
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _showAttachmentPreview(PlatformFile file) {
    final extension = file.extension?.toLowerCase();
    final canPreviewImage =
        (extension == 'jpg' || extension == 'jpeg' || extension == 'png') &&
        file.bytes != null;

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(file.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (canPreviewImage)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  file.bytes!,
                  fit: BoxFit.contain,
                  height: 220,
                ),
              )
            else ...[
              Icon(
                extension == 'pdf'
                    ? Icons.picture_as_pdf_outlined
                    : Icons.insert_drive_file_outlined,
                size: 48,
                color: AppColors.primaryRed,
              ),
              const SizedBox(height: 12),
              Text(
                extension == 'pdf'
                    ? 'Pratinjau PDF belum tersedia.'
                    : 'File pendukung siap dilampirkan.',
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 12),
            Text(_formatFileSize(file.size)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  String _formatFileSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '$bytes B';
  }

  IconData _iconForSubmissionType(String type) {
    return switch (type) {
      'Cuti' => Icons.event_available_outlined,
      'Izin' => Icons.event_note_outlined,
      _ => Icons.category_outlined,
    };
  }

  Widget _fieldLeadingIcon(IconData icon) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.historyRedSoft,
          borderRadius: BorderRadius.circular(8),
        ),
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(icon, color: AppColors.primaryRed, size: 18),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final durationInDays = _startDate == null || _endDate == null
        ? null
        : _endDate!.difference(_startDate!).inDays + 1;

    return CustomScrollView(
      slivers: [
        const AppPageHeader(
          title: 'Pengajuan Cuti & Izin',
          centerTitle: true,
          actions: [
            Padding(
              padding: EdgeInsets.only(right: 16),
              child: NotificationHeaderButton(),
            ),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          sliver: SliverToBoxAdapter(
            child: StaggeredEntranceList(
              spacingAfter: const [24, 24, 24, 0],
              children: [
                const _InformationBanner(),
                _SubmissionCard(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Data Pengajuan',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: AppColors.primaryNavy,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          key: ValueKey(_formVersion),
                          initialValue: _submissionType,
                          decoration: _inputDecoration(
                            context,
                            labelText: 'Jenis Pengajuan',
                            prefixIcon: _fieldLeadingIcon(
                              Icons.category_outlined,
                            ),
                          ),
                          isExpanded: true,
                          menuMaxHeight: 240,
                          borderRadius: BorderRadius.circular(16),
                          dropdownColor: AppColors.card,
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AppColors.primaryRed,
                          ),
                          selectedItemBuilder: (context) => _submissionTypes
                              .map(
                                (type) => Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    type,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: AppColors.primaryNavy,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ),
                              )
                              .toList(),
                          items: _submissionTypes
                              .map(
                                (type) => DropdownMenuItem<String>(
                                  value: type,
                                  child: Row(
                                    children: [
                                      _fieldLeadingIcon(
                                        _iconForSubmissionType(type),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        type,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              color: AppColors.primaryNavy,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _submissionType = value),
                          validator: (value) =>
                              value == null ? 'Pilih jenis pengajuan.' : null,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _startDateController,
                                readOnly: true,
                                onTap: () => _selectDate(isStartDate: true),
                                decoration: _inputDecoration(
                                  context,
                                  labelText: 'Tanggal Mulai',
                                  hintText: 'Pilih tanggal',
                                  prefixIcon: _fieldLeadingIcon(
                                    Icons.calendar_today_outlined,
                                  ),
                                ),
                                validator: (_) => _startDate == null
                                    ? 'Pilih tanggal mulai.'
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _endDateController,
                                readOnly: true,
                                onTap: () => _selectDate(isStartDate: false),
                                decoration: _inputDecoration(
                                  context,
                                  labelText: 'Tanggal Selesai',
                                  hintText: 'Pilih tanggal',
                                  prefixIcon: _fieldLeadingIcon(
                                    Icons.calendar_today_outlined,
                                  ),
                                ),
                                validator: (_) {
                                  if (_endDate == null) {
                                    return 'Pilih tanggal selesai.';
                                  }
                                  if (_startDate != null &&
                                      _endDate!.isBefore(_startDate!)) {
                                    return 'Tanggal tidak valid.';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            durationInDays == null
                                ? 'Pilih kedua tanggal untuk melihat durasi.'
                                : 'Durasi: $durationInDays Hari',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: AppColors.primaryRed,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _reasonController,
                          minLines: 3,
                          maxLines: 5,
                          maxLength: 250,
                          buildCounter: (
                            context, {
                            required currentLength,
                            required isFocused,
                            maxLength,
                          }) => null,
                          decoration: _inputDecoration(
                            context,
                            labelText: 'Alasan Pengajuan',
                            hintText: 'Tuliskan alasan pengajuan...',
                            alignLabelWithHint: true,
                          ),
                          onChanged: (_) => setState(() {}),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Tuliskan alasan pengajuan.'
                              : null,
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            '${_reasonController.text.length}/250',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _AttachmentCard(
                  attachment: _attachment,
                  formatFileSize: _formatFileSize,
                  onPick: _selectAttachment,
                  onRemove: () => setState(() => _attachment = null),
                  onView: _showAttachmentPreview,
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _submit,
                        icon: const Icon(Icons.send_outlined),
                        label: const Text('Ajukan Pengajuan'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryRed,
                          foregroundColor: AppColors.whitePrimary,
                          minimumSize: const Size.fromHeight(50),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _resetForm,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Reset Form'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

InputDecoration _inputDecoration(
  BuildContext context, {
  String? labelText,
  String? hintText,
  Widget? prefixIcon,
  bool alignLabelWithHint = false,
}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: AppColors.border),
  );
  return InputDecoration(
    labelText: labelText,
    hintText: hintText,
    prefixIcon: prefixIcon,
    alignLabelWithHint: alignLabelWithHint,
    labelStyle: Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: AppColors.textSecondary),
    floatingLabelStyle: Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: AppColors.primaryRed),
    hintStyle: Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: AppColors.textSecondary),
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: const BorderSide(color: AppColors.primaryRed, width: 1.5),
    ),
    errorBorder: border.copyWith(
      borderSide: const BorderSide(color: AppColors.primaryRed),
    ),
    focusedErrorBorder: border.copyWith(
      borderSide: const BorderSide(color: AppColors.primaryRed, width: 1.5),
    ),
  );
}

class _InformationBanner extends StatelessWidget {
  const _InformationBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.info,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Silakan lengkapi data pengajuan sesuai kebutuhan. '
              'Pengajuan akan diproses oleh Pengawas Fungsi dan Manager.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.info, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmissionCard extends StatelessWidget {
  final Widget child;

  const _SubmissionCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _AttachmentCard extends StatelessWidget {
  final PlatformFile? attachment;
  final String Function(int bytes) formatFileSize;
  final VoidCallback onPick;
  final VoidCallback onRemove;
  final ValueChanged<PlatformFile> onView;

  const _AttachmentCard({
    required this.attachment,
    required this.formatFileSize,
    required this.onPick,
    required this.onRemove,
    required this.onView,
  });

  @override
  Widget build(BuildContext context) {
    return _SubmissionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lampiran',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.primaryNavy,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          if (attachment == null)
            CustomPaint(
              painter: const _DashedBorderPainter(color: AppColors.border),
              child: Material(
                color: AppColors.card,
                child: InkWell(
                  onTap: onPick,
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: double.infinity,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 24,
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.cloud_upload_outlined,
                            size: 32,
                            color: AppColors.primaryRed,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Unggah Dokumen Pendukung',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'PDF, JPG, PNG • Maks. 5 MB',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            )
          else
            _SelectedAttachment(
              attachment: attachment!,
              formatFileSize: formatFileSize,
              onRemove: onRemove,
              onView: onView,
            ),
        ],
      ),
    );
  }
}

class _SelectedAttachment extends StatelessWidget {
  final PlatformFile attachment;
  final String Function(int bytes) formatFileSize;
  final VoidCallback onRemove;
  final ValueChanged<PlatformFile> onView;

  const _SelectedAttachment({
    required this.attachment,
    required this.formatFileSize,
    required this.onRemove,
    required this.onView,
  });

  @override
  Widget build(BuildContext context) {
    final isPdf = attachment.extension?.toLowerCase() == 'pdf';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
            color: AppColors.primaryRed,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  attachment.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatFileSize(attachment.size),
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => onView(attachment),
            child: const Text('Lihat'),
          ),
          IconButton(
            onPressed: onRemove,
            tooltip: 'Hapus lampiran',
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.primaryRed,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;

  const _DashedBorderPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + 6, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}
