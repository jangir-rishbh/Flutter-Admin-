import 'package:flutter/material.dart';

class HorizontalScrollState {
  final bool hasOverflow;
  final bool canScrollLeft;
  final bool canScrollRight;

  const HorizontalScrollState({
    this.hasOverflow = false,
    this.canScrollLeft = false,
    this.canScrollRight = false,
  });

  @override
  bool operator ==(Object other) =>
      other is HorizontalScrollState &&
      other.hasOverflow == hasOverflow &&
      other.canScrollLeft == canScrollLeft &&
      other.canScrollRight == canScrollRight;

  @override
  int get hashCode => Object.hash(hasOverflow, canScrollLeft, canScrollRight);
}

/// Wraps wide tables, matrices, and horizontal strips with:
/// - Always-visible, draggable bottom horizontal scrollbar
/// - Clickable Left / Right scroll buttons whenever content overflows horizontally
/// - Zero full-child rebuilds while scrolling
class HorizontalScrollBox extends StatefulWidget {
  final Widget child;
  final double scrollStep;
  final bool showControls;
  final String? hintText;

  const HorizontalScrollBox({
    super.key,
    required this.child,
    this.scrollStep = 260,
    this.showControls = true,
    this.hintText,
  });

  @override
  State<HorizontalScrollBox> createState() => _HorizontalScrollBoxState();
}

class _HorizontalScrollBoxState extends State<HorizontalScrollBox> {
  final ScrollController _ctrl = ScrollController();
  final ValueNotifier<HorizontalScrollState> _state =
      ValueNotifier(const HorizontalScrollState());
  bool _pendingSync = false;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(_updateStateFromController);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateStateFromController());
  }

  @override
  void dispose() {
    _ctrl.removeListener(_updateStateFromController);
    _ctrl.dispose();
    _state.dispose();
    super.dispose();
  }

  void _scheduleSync() {
    if (_pendingSync) return;
    _pendingSync = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pendingSync = false;
      if (mounted) _updateStateFromController();
    });
  }

  void _updateStateFromController() {
    if (!_ctrl.hasClients) return;
    final pos = _ctrl.position;
    final max = pos.maxScrollExtent;
    final offset = pos.pixels;
    final next = HorizontalScrollState(
      hasOverflow: max > 2.0,
      canScrollLeft: offset > 2.0,
      canScrollRight: offset < max - 2.0,
    );
    if (_state.value != next) {
      _state.value = next;
    }
  }

  Future<void> _scrollBy(double delta) async {
    if (!_ctrl.hasClients) return;
    final pos = _ctrl.position;
    final target = (pos.pixels + delta).clamp(0.0, pos.maxScrollExtent);
    await _ctrl.animateTo(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NotificationListener<ScrollMetricsNotification>(
          onNotification: (_) {
            _scheduleSync();
            return false;
          },
          child: ScrollbarTheme(
            data: ScrollbarTheme.of(context).copyWith(
              thickness: WidgetStateProperty.all(8),
              radius: const Radius.circular(6),
              thumbColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.hovered) ||
                    states.contains(WidgetState.dragged)) {
                  return cs.primary.withValues(alpha: 0.85);
                }
                return cs.primary.withValues(alpha: 0.48);
              }),
              trackColor: WidgetStateProperty.all(
                cs.surfaceContainerHighest.withValues(alpha: 0.55),
              ),
              trackBorderColor: WidgetStateProperty.all(
                cs.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            child: Scrollbar(
              controller: _ctrl,
              thumbVisibility: true,
              trackVisibility: true,
              interactive: true,
              scrollbarOrientation: ScrollbarOrientation.bottom,
              child: SingleChildScrollView(
                controller: _ctrl,
                scrollDirection: Axis.horizontal,
                primary: false,
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 12),
                child: widget.child,
              ),
            ),
          ),
        ),
        if (widget.showControls)
          ValueListenableBuilder<HorizontalScrollState>(
            valueListenable: _state,
            builder: (context, st, _) {
              if (!st.hasOverflow) return const SizedBox.shrink();
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
                  border: Border(
                    top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.45)),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.swap_horiz_rounded, size: 15, color: cs.onSurfaceVariant),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        widget.hintText ?? 'Scroll left / right to view all columns',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _ScrollArrowButton(
                      icon: Icons.chevron_left_rounded,
                      tooltip: 'Scroll Left',
                      enabled: st.canScrollLeft,
                      onPressed: () => _scrollBy(-widget.scrollStep),
                    ),
                    const SizedBox(width: 6),
                    _ScrollArrowButton(
                      icon: Icons.chevron_right_rounded,
                      tooltip: 'Scroll Right',
                      enabled: st.canScrollRight,
                      onPressed: () => _scrollBy(widget.scrollStep),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

class _ScrollArrowButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onPressed;

  const _ScrollArrowButton({
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: enabled ? cs.surface : cs.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            width: 28,
            height: 24,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: enabled ? cs.outline : cs.outlineVariant.withValues(alpha: 0.4),
              ),
            ),
            child: Icon(
              icon,
              size: 18,
              color: enabled ? cs.onSurface : cs.onSurfaceVariant.withValues(alpha: 0.35),
            ),
          ),
        ),
      ),
    );
  }
}
