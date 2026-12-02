import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class TablePaginationFooter extends StatelessWidget {
  final int page;
  final int totalPages;
  final int totalItems;
  final int currentCount;
  final String itemLabel;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  const TablePaginationFooter({
    super.key,
    required this.page,
    required this.totalPages,
    required this.totalItems,
    required this.currentCount,
    this.itemLabel = 'items',
    this.onPrev,
    this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: c.surfaceSubtle.withValues(alpha: c.isDark ? 0.5 : 0.7),
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Text(
            'Showing $currentCount of $totalItems $itemLabel • Page $page of ${totalPages < 1 ? 1 : totalPages}',
            style: TextStyle(fontSize: 12, color: c.textMuted, fontWeight: FontWeight.w500),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton.icon(
                onPressed: page > 1 ? onPrev : null,
                icon: const Icon(Icons.chevron_left_rounded, size: 17),
                label: const Text('Prev'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: page < totalPages ? onNext : null,
                icon: const Icon(Icons.chevron_right_rounded, size: 17),
                label: const Text('Next'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
