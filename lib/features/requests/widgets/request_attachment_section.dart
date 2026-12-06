import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/requests/widgets/request_form_parts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

/// Optional supporting document: pick, show name and size, preview (images
/// only; there is no in-app PDF viewer) and remove. Errors appear inline.
class RequestAttachmentSection extends StatelessWidget {
  final PlatformFile? attachment;
  final String? errorText;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  /// Null hides the preview action (PDF, or no bytes to show).
  final VoidCallback? onView;

  const RequestAttachmentSection({
    super.key,
    required this.attachment,
    required this.onPick,
    required this.onRemove,
    this.onView,
    this.errorText,
  });

  /// "1,2 MB", "512 KB", "900 B".
  static String formatSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} MB';
    }
    if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '$bytes B';
  }

  @override
  Widget build(BuildContext context) {
    final file = attachment;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const RequestFieldLabel(
          'Lampiran (opsional)',
          helper: 'PDF, JPG, atau PNG. Maksimal 5 MB.',
          excludeFromSemantics: false,
        ),
        if (file == null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.buttonHeight,
              ),
              child: OutlinedButton.icon(
                onPressed: onPick,
                icon: const Icon(Icons.attach_file_rounded),
                label: const Text('Pilih file'),
              ),
            ),
          )
        else
          _SelectedFile(file: file, onView: onView, onRemove: onRemove),
        if (errorText != null) RequestFieldError(errorText!),
      ],
    );
  }
}

class _SelectedFile extends StatelessWidget {
  final PlatformFile file;
  final VoidCallback? onView;
  final VoidCallback onRemove;

  const _SelectedFile({
    required this.file,
    required this.onView,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final isPdf = file.extension?.toLowerCase() == 'pdf';
    final size = RequestAttachmentSection.formatSize(file.size);
    const buttonMinSize = Size(
      AppSizes.minTouchTarget,
      AppSizes.minTouchTarget,
    );

    return Card(
      semanticContainer: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              label: 'Lampiran ${file.name}, $size',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      isPdf
                          ? Icons.picture_as_pdf_outlined
                          : Icons.image_outlined,
                      color: colorScheme.secondary,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            file.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyLarge?.copyWith(
                              color: colorScheme.secondary,
                            ),
                          ),
                          Text(
                            size,
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: AppSpacing.sm,
              children: [
                if (onView != null)
                  TextButton(
                    onPressed: onView,
                    style: TextButton.styleFrom(minimumSize: buttonMinSize),
                    child: const Text('Lihat'),
                  ),
                TextButton(
                  onPressed: onRemove,
                  style: TextButton.styleFrom(
                    minimumSize: buttonMinSize,
                    foregroundColor: colorScheme.error,
                  ),
                  child: Semantics(
                    label: 'Hapus lampiran',
                    excludeSemantics: true,
                    child: const Text('Hapus'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
