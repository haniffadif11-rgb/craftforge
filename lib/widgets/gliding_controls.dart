import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/addon_models.dart';

/// Category chip row (`Semua`, `Addons`, `Mods`, `Texture`, `Shaders`)
/// with ONE single gliding active pill matching `craftforge_try.html`.
class GlidingCategoryChips extends StatefulWidget {
  final AddonCategory selected;
  final ValueChanged<AddonCategory> onChanged;
  final CfPalette palette;

  const GlidingCategoryChips({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.palette,
  });

  static const items = <(AddonCategory, String)>[
    (AddonCategory.all, 'Semua'),
    (AddonCategory.addons, 'Addons'),
    (AddonCategory.mods, 'Mods'),
    (AddonCategory.texture, 'Texture'),
    (AddonCategory.shaders, 'Shaders'),
  ];

  @override
  State<GlidingCategoryChips> createState() => _GlidingCategoryChipsState();
}

class _GlidingCategoryChipsState extends State<GlidingCategoryChips> {
  final List<GlobalKey> _keys =
      List.generate(GlidingCategoryChips.items.length, (_) => GlobalKey());
  final GlobalKey _rowKey = GlobalKey();
  double _pillLeft = 0;
  double _pillWidth = 64;
  bool _measured = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measurePill());
  }

  @override
  void didUpdateWidget(covariant GlidingCategoryChips old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _measurePill());
    }
  }

  void _measurePill() {
    if (!mounted) return;
    final idx = GlidingCategoryChips.items
        .indexWhere((e) => e.$1 == widget.selected);
    if (idx < 0) return;
    final rowCtx = _rowKey.currentContext;
    final chipCtx = _keys[idx].currentContext;
    if (rowCtx == null || chipCtx == null) return;
    final rowBox = rowCtx.findRenderObject() as RenderBox?;
    final chipBox = chipCtx.findRenderObject() as RenderBox?;
    if (rowBox == null || chipBox == null || !rowBox.attached || !chipBox.attached) {
      return;
    }
    final offset = chipBox.localToGlobal(Offset.zero, ancestor: rowBox);
    setState(() {
      _pillLeft = offset.dx;
      _pillWidth = chipBox.size.width;
      _measured = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        key: _rowKey,
        height: 34,
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            if (_measured)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 340),
                curve: CfCurves.springOut,
                left: _pillLeft,
                top: 2,
                width: _pillWidth,
                height: 30,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < GlidingCategoryChips.items.length; i++) ...[
                  _ChipLabel(
                    key: _keys[i],
                    label: GlidingCategoryChips.items[i].$2,
                    active:
                        widget.selected == GlidingCategoryChips.items[i].$1,
                    palette: p,
                    showFallbackFill: !_measured &&
                        widget.selected == GlidingCategoryChips.items[i].$1,
                    onTap: () =>
                        widget.onChanged(GlidingCategoryChips.items[i].$1),
                  ),
                  if (i < GlidingCategoryChips.items.length - 1)
                    const SizedBox(width: 4),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipLabel extends StatelessWidget {
  final String label;
  final bool active;
  final CfPalette palette;
  final bool showFallbackFill;
  final VoidCallback onTap;

  const _ChipLabel({
    super.key,
    required this.label,
    required this.active,
    required this.palette,
    required this.showFallbackFill,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 13),
        alignment: Alignment.center,
        decoration: showFallbackFill
            ? BoxDecoration(
                color: palette.accent,
                borderRadius: BorderRadius.circular(999),
              )
            : null,
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 220),
          style: TextStyle(
            color: active ? palette.onAccent : palette.fg2,
            fontSize: 12,
            fontWeight: active ? FontWeight.w700 : FontWeight.w600,
          ),
          child: Text(label),
        ),
      ),
    );
  }
}

/// Exact HTML `.seg-slide` segmented switcher (`Semua | Bedrock | Java`).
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
    final p = palette;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(3),
      height: 38,
      decoration: BoxDecoration(
        color: p.card2,
        borderRadius: BorderRadius.circular(12),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segWidth = constraints.maxWidth / 3;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 360),
                curve: CfCurves.springOut,
                left: _activeIndex * segWidth,
                top: 0,
                bottom: 0,
                width: segWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: p.isLight ? 0.10 : 0.25,
                        ),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  _SegTab(
                    label: 'Semua',
                    active: selected == null,
                    activeColor: p.fg,
                    inactiveColor: p.fg2,
                    onTap: () => onChanged(null),
                  ),
                  _SegTab(
                    label: 'Bedrock',
                    active: selected == MinecraftEdition.bedrock,
                    activeColor: p.fg,
                    inactiveColor: p.fg2,
                    onTap: () => onChanged(MinecraftEdition.bedrock),
                  ),
                  _SegTab(
                    label: 'Java',
                    active: selected == MinecraftEdition.java,
                    activeColor: p.fg,
                    inactiveColor: p.fg2,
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
              fontSize: 12.2,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
            ),
            child: Text(label),
          ),
        ),
      ),
    );
  }
}
