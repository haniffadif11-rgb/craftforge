import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class IosSectionHeader extends StatelessWidget {
  final String title;
  final CfPalette palette;

  const IosSectionHeader({
    super.key,
    required this.title,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 20, 20, 7),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: palette.fg3,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.55,
        ),
      ),
    );
  }
}

class IosInsetGroup extends StatelessWidget {
  final List<Widget> children;
  final CfPalette palette;

  const IosInsetGroup({
    super.key,
    required this.children,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.line, width: 0.8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(
                height: 0.7,
                thickness: 0.7,
                indent: 58,
                endIndent: 0,
                color: palette.line,
              ),
          ],
        ],
      ),
    );
  }
}

class IosRowIcon extends StatelessWidget {
  final Widget child;
  final Color? bgColor;

  const IosRowIcon({
    super.key,
    required this.child,
    this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: bgColor ?? const Color(0xFF27272A),
        borderRadius: BorderRadius.circular(7.5),
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}

class IosSettingRow extends StatelessWidget {
  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool showChevron;
  final VoidCallback? onTap;
  final CfPalette palette;

  const IosSettingRow({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.showChevron = false,
    this.onTap,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11.5),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: palette.fg,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.2,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 1.5),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: palette.fg3,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
          if (showChevron) ...[
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, color: palette.fg3, size: 20),
          ],
        ],
      ),
    );

    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      child: row,
    );
  }
}

class IosPillSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final CfPalette palette;

  const IosPillSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final trackColor = value
        ? (palette.isEmerald ? const Color(0xFF16A34A) : palette.accent)
        : palette.card2;
    final knobColor = value ? palette.onAccent : Colors.white;

    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: CfCurves.smoothOut,
        width: 48,
        height: 28,
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          color: trackColor,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: value ? Colors.transparent : palette.lineStrong,
            width: 0.8,
          ),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 220),
          curve: CfCurves.springOut,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: knobColor,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 4,
                  offset: Offset(0, 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
