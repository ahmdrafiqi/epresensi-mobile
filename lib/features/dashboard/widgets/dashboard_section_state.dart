import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:flutter/material.dart';

enum DashboardSectionStatus { loading, empty, error }

class DashboardSectionState extends StatelessWidget {
  final DashboardSectionStatus status;
  final String title;
  final String message;
  final VoidCallback? onRetry;

  const DashboardSectionState({
    super.key,
    required this.status,
    required this.title,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isLoading = status == DashboardSectionStatus.loading;
    final isError = status == DashboardSectionStatus.error;
    final icon = isError ? Icons.error_outline : Icons.inbox_outlined;
    final semanticsLabel = isLoading
        ? 'Memuat. $title. $message'
        : '$title. $message';

    return Semantics(
      container: true,
      liveRegion: true,
      label: semanticsLabel,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 128),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading)
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primaryRed,
                ),
              )
            else
              Icon(
                icon,
                size: 24,
                color: isError ? AppColors.primaryRed : AppColors.textSecondary,
              ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppColors.primaryNavy,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
            if (isError && onRetry != null) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Coba lagi'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryRed,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
