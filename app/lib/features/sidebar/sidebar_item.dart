import 'package:flutter/widgets.dart';

import '../../app/components/components.dart';
import '../../app/motion/animated_number.dart';
import '../../app/motion/motion.dart';
import '../../app/theme/haul_theme.dart';

/// One row: an icon, a name, and a count or a shortcut. It owns no highlight; the
/// sidebar slides one highlight shape behind all the rows.
class SidebarItem extends StatelessWidget {
  const SidebarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPressed,
    this.count,
    this.shortcut,
    super.key,
  });

  static const height = 32.0;

  final IconData icon;
  final String label;
  final int? count;
  final String? shortcut;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = HaulTheme.of(context);
    final count = this.count;
    final c = theme.colors;
    return HaulPressable(
      onPressed: onPressed,
      semanticLabel: count == null ? label : '$label, $count',
      scale: false,
      builder: (context, s) {
        final fg = selected || s.hovered ? c.textPrimary : c.textSecondary;
        return SizedBox(
          height: height,
          child: AnimatedContainer(
            duration: Motion.of(context, Motion.hover),
            curve: Motion.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: s.hovered && !selected
                  ? theme.hoverFill
                  : theme.hoverFill.withAlpha(0),
              borderRadius: BorderRadius.circular(HaulRadii.control),
            ),
            child: Row(
              children: [
                HaulIcon(icon, size: 16, color: fg),
                const SizedBox(width: 8),
                Expanded(
                  child: AnimatedDefaultTextStyle(
                    duration: Motion.of(context, Motion.hover),
                    style: theme.text.body.copyWith(
                      color: fg,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (shortcut != null)
                  Text(shortcut!, style: theme.text.caption),
                if (count != null)
                  AnimatedNumber(
                    value: count.toDouble(),
                    format: (v) => v.round().toString(),
                    style: theme.text.numericSecondary.copyWith(color: fg),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
