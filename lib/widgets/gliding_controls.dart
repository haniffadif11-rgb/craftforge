import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/addon_models.dart';

/// Category chip row (`Semua`, `Addons`, `Mods`, `Texture`, `Shaders`)
/// with a smooth gliding pill highlight.
class GlidingCategoryChips extends StatelessWidget {
  final AddonCategory selected;
  final ValueChanged<AddonCategory> onChanged;
  final CfPalette palette;

  const GlidingCategoryChips({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.palette,
  });

  static const _items = <(AddonCategory, String)>[
    (AddonCategory.all, 'Semua'),
    (AddonCategory.addons, 'Addons'),
    (AddonCategory.mods, 'Mods'),
    (AddonCategory.texture, 'Texture'),
    (AddonCategory.shaders, 'Shaders'),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final (cat, label) in _items) ...[
            _ChipButton(
              label: label,
              active: selected == cat,
              palette: palette,
              onTap: () => onChanged(cat),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _ChipButton extends StatelessWidget {
  final String label;
  final bool active;
  final CfPalette palette;
  final VoidCallback onTap;

  const _ChipButton({
    required this.label,
    required this.active,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: CfCurves.springOut,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(
          color: active ? palette.accent : palette.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? palette.accent : palette.line,
            width: 1,
          ),
        ),
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 220),
          style: TextStyle(
            color: active ? palette.onAccent : palette.fg2,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
          ),
          child: Text(label),
        ),
      ),
    );
  }
}

/// Smooth gliding segmented switcher for `Semua | Bedrock | Java`.
class GlidingEditionSwitcher extends StatelessWidget {
  final MinecraftEdition? selected; // null = Semua
  final ValueChanged<MinecraftEdition?> onChanged;
  final CfPalette palette;

  const GlidingEditionSwitcher({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.palette,
  });

  int get _activeIndex {
    if (selected == null) return 0;
    return selected == MinecraftEdition.bedrock ? 1 : 2;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(4),
      height: 42,
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.line),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segWidth = constraints.maxWidth / 3;
          final thumbColor = switch (selected) {
            MinecraftEdition.bedrock => palette.bedrockBg,
            MinecraftEdition.java => palette.javaBg,
            null => palette.card2,
          };
          final thumbBorder = switch (selected) {
            MinecraftEdition.bedrock => palette.bedrockBorder,
            MinecraftEdition.java => palette.javaBorder,
            null => palette.lineStrong,
          };

          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 340),
                curve: CfCurves.springOut,
                left: _activeIndex * segWidth,
                top: 0,
                bottom: 0,
                width: segWidth,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  decoration: BoxDecoration(
                    color: thumbColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: thumbBorder, width: 0.9),
                  ),
                ),
              ),
              Row(
                children: [
                  _SegTab(
                    label: 'Semua',
                    active: selected == null,
                    activeColor: palette.fg,
                    inactiveColor: palette.fg2,
                    onTap: () => onChanged(null),
                  ),
                  _SegTab(
                    label: 'Bedrock',
                    active: selected == MinecraftEdition.bedrock,
                    activeColor: palette.bedrockFg,
                    inactiveColor: palette.fg2,
                    onTap: () => onChanged(MinecraftEdition.bedrock),
                  ),
                  _SegTab(
                    label: 'Java',
                    active: selected == MinecraftEdition.java,
                    activeColor: palette.javaFg,
                    inactiveColor: palette.fg2,
                    onTap: () => onChanged(MinecraftEdition.java),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SegTab extends StatelessWidget {
  final String label;
  final bool active;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  const _SegTab({
    required this.label,
    required this.active,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: TextStyle(
              color: active ? activeColor : inactiveColor,
              fontSize: 12.8,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              letterSpacing: -0.1,
            ),
            child: Text(label),
          ),
        ),
      ),
    );
  }
}
