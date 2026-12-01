import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// Official Ma Baba Cloth Store / AdminStore logo widget with crisp framing
/// for both Light and Dark themes.
class MaBabaLogo extends StatelessWidget {
  final double size;
  final bool showBorder;
  final bool isCircular;

  const MaBabaLogo({
    super.key,
    this.size = 36,
    this.showBorder = true,
    this.isCircular = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: isCircular ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircular ? null : BorderRadius.circular(size * 0.26),
        border: showBorder
            ? Border.all(
                color: isCircular ? AppColors.primary.withValues(alpha: 0.35) : c.borderStrong,
                width: isCircular ? 2 : 1,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: c.isDark ? 0.28 : 0.08),
            blurRadius: isCircular ? 14 : 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.all(size * (isCircular ? 0.1 : 0.08)),
      child: Image.asset(
        'assets/images/logo.png',
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Container(
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: isCircular ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: isCircular ? null : BorderRadius.circular(size * 0.18),
          ),
          alignment: Alignment.center,
          child: Text(
            'MB',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: size * 0.38,
            ),
          ),
        ),
      ),
    );
  }
}
