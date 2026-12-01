import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// Reusable System / Light / Dark Mode Switcher pill for Header & Login screen.
class ThemeModePill extends StatelessWidget {
  final bool compact;

  const ThemeModePill({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) {
        final mode = ThemeController.instance.themeMode;
        final c = context.colors;

        return Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: c.surfaceSubtle,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: c.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Segment(
                icon: Icons.brightness_auto_outlined,
                label: 'System',
                tooltip: 'System theme',
                compact: compact,
                selected: mode == ThemeMode.system,
                onTap: () => ThemeController.instance.setThemeMode(ThemeMode.system),
              ),
              _Segment(
                icon: Icons.light_mode_outlined,
                label: 'Light',
                tooltip: 'Light mode',
                compact: compact,
                selected: mode == ThemeMode.light,
                onTap: () => ThemeController.instance.setThemeMode(ThemeMode.light),
              ),
              _Segment(
                icon: Icons.dark_mode_outlined,
                label: 'Dark',
                tooltip: 'Dark mode',
                compact: compact,
                selected: mode == ThemeMode.dark,
                onTap: () => ThemeController.instance.setThemeMode(ThemeMode.dark),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Segment extends StatelessWidget {
  final IconData icon;
  final String label;
  final String tooltip;
  final bool compact;
  final bool selected;
  final VoidCallback onTap;

  const _Segment({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.compact,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 10,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            color: selected ? c.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: selected ? Border.all(color: c.borderStrong, width: 0.8) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected ? c.primary : c.textMuted,
              ),
              if (!compact) ...[
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? c.textPrimary : c.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
