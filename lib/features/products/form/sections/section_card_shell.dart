import 'package:flutter/material.dart';

/// Wraps a lazy ListView section with AutomaticKeepAliveClientMixin and RepaintBoundary
/// so scrolling stays smooth without losing form controllers or focus.
class KeepAliveSection extends StatefulWidget {
  final Widget child;
  const KeepAliveSection({super.key, required this.child});

  @override
  State<KeepAliveSection> createState() => _KeepAliveSectionState();
}

class _KeepAliveSectionState extends State<KeepAliveSection> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RepaintBoundary(child: widget.child);
  }
}

/// GPU-friendly section container (zero blur shadows, RepaintBoundary, optional collapse).
class SectionCardShell extends StatefulWidget {
  final String stepNum;
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;
  final bool collapsible;
  final bool initiallyExpanded;

  const SectionCardShell({
    super.key,
    required this.stepNum,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
    this.collapsible = true,
    this.initiallyExpanded = true,
  });

  @override
  State<SectionCardShell> createState() => _SectionCardShellState();
}

class _SectionCardShellState extends State<SectionCardShell> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.55)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: widget.collapsible ? () => setState(() => _expanded = !_expanded) : null,
                borderRadius: BorderRadius.circular(8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      height: 34,
                      width: 34,
                      decoration: BoxDecoration(
                        color: cs.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(widget.icon, size: 18, color: cs.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${widget.stepNum}. ${widget.title}',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.subtitle,
                            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    if (widget.collapsible)
                      Icon(
                        _expanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                        color: cs.onSurfaceVariant,
                      ),
                  ],
                ),
              ),
              if (_expanded) ...[
                const Divider(height: 24),
                widget.child,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
