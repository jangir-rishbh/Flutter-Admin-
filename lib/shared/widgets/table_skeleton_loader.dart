import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class TableSkeletonLoader extends StatefulWidget {
  final int rows;

  const TableSkeletonLoader({super.key, this.rows = 6});

  @override
  State<TableSkeletonLoader> createState() => _TableSkeletonLoaderState();
}

class _TableSkeletonLoaderState extends State<TableSkeletonLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final alpha = 0.35 + (_ctrl.value * 0.35);
        final barColor = c.borderStrong.withValues(alpha: alpha);
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: List.generate(widget.rows, (i) {
              return Padding(
                padding: EdgeInsets.only(bottom: i == widget.rows - 1 ? 0 : 14),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: barColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 12,
                            width: 190,
                            decoration: BoxDecoration(color: barColor, borderRadius: BorderRadius.circular(6)),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: 10,
                            width: 115,
                            decoration: BoxDecoration(color: barColor, borderRadius: BorderRadius.circular(6)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: Container(
                        height: 12,
                        decoration: BoxDecoration(color: barColor, borderRadius: BorderRadius.circular(6)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Container(
                      width: 72,
                      height: 24,
                      decoration: BoxDecoration(color: barColor, borderRadius: BorderRadius.circular(999)),
                    ),
                  ],
                ),
              );
            }),
          ),
        );
      },
    );
  }
}
