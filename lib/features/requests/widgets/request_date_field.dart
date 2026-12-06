import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/shared/formatting/indonesian_date.dart';
import 'package:flutter/material.dart';

/// Read-only date value that opens the native picker on tap.
///
/// Announced as a button ("Tanggal mulai, wajib diisi, Senin, 7 Desember
/// 2026"), not as an editable text field. The value wraps instead of
/// truncating at large text sizes.
class RequestDateField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final VoidCallback onTap;
  final FocusNode? focusNode;
  final String? errorText;

  const RequestDateField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.focusNode,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final valueText = value == null
        ? 'Pilih tanggal'
        : IndonesianDate.dateWithWeekday(value!);

    return Semantics(
      button: true,
      label: '$label, wajib diisi',
      value: value == null ? 'belum dipilih' : valueText,
      hint: errorText,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        focusNode: focusNode,
        borderRadius: AppRadius.control,
        child: InputDecorator(
          isEmpty: false,
          decoration: InputDecoration(
            errorText: errorText,
            // Never truncate the message at large text sizes.
            errorMaxLines: 10,
            suffixIcon: const Icon(Icons.expand_more_rounded),
          ),
          child: Text(
            valueText,
            style: textTheme.bodyLarge?.copyWith(
              color: value == null
                  ? colorScheme.onSurfaceVariant
                  : colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
