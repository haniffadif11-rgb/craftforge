import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../providers/app_state.dart';
import '../widgets/addon_poster_card.dart';
import '../widgets/edition_badge.dart';
import '../widgets/gliding_controls.dart';
import 'addon_detail_screen.dart';

class ExploreScreen extends StatefulWidget {
  final AppState state;

  const ExploreScreen({super.key, required this.state});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 320) {
      widget.state.loadCatalog(reset: false);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final p = s.palette;
    final bottomPad = MediaQuery.of(context).padding.bottom + 104;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: p.accent,
        backgroundColor: p.card,
        onRefresh: () => s.loadCatalog(reset: true),
        child: CustomScrollView(
          controller: _scrollCtrl,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            // Header with Sun/Moon display mode toggle
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Jelajah',
                            style: TextStyle(
                              color: p.fg,
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.9,
                              height: 1.05,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Addon Bedrock & Mod Java terkini',
                            style: TextStyle(
                              color: p.fg2,
                              fontSize: 12.8,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: s.toggleDisplayMode,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: p.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: p.line),
                        ),
                        alignment: Alignment.center,
                        child: SunMoonIcon(
                          showSun: !p.isLight,
                          color: p.fg,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Search box
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: s.updateSearchQuery,
                  style: TextStyle(color: p.fg, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Cari addon, mod, shader, atau tekstur...',
                    hintStyle: TextStyle(color: p.fg3, fontSize: 13.5),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: p.fg3,
                      size: 20,
                    ),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              s.updateSearchQuery('');
                              setState(() {});
                            },
                            icon: Icon(
                              Icons.close_rounded,
                              color: p.fg3,
                              size: 18,
                            ),
                          )
                        : null,
                    filled: true,
                    fillColor: p.card,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: p.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: p.line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: p.lineStrong),
                    ),
                  ),
                ),
              ),
            ),
            // Category chips ABOVE
            SliverToBoxAdapter(
              child: GlidingCategoryChips(
                selected: s.selectedCategory,
                onChanged: s.setCategoryFilter,
                palette: p,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 10)),
            // `Semua | Bedrock | Java` segmented switcher BELOW
            SliverToBoxAdapter(
              child: GlidingEditionSwitcher(
                selected: s.selectedEdition,
                onChanged: s.setEditionFilter,
                palette: p,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            // Body content
            if (s.isLoadingCatalog && s.catalogItems.isEmpty)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPad),
                sliver: SliverList.builder(
                  itemCount: 4,
                  itemBuilder: (_, __) => _SkeletonCard(palette: p),
                ),
              )
            else if (s.catalogError != null && s.catalogItems.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(28, 16, 28, bottomPad),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.cloud_off_rounded,
                        color: p.fg3,
                        size: 46,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        s.catalogError!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: p.fg2,
                          fontSize: 14,
                          height: 1.45,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: p.onAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => s.loadCatalog(reset: true),
                        child: const Text(
                          'Cuba Lagi',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else if (s.catalogItems.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(28, 16, 28, bottomPad),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search_off_rounded, color: p.fg3, size: 46),
                      const SizedBox(height: 12),
                      Text(
                        'Tiada hasil ditemui untuk penapis ini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: p.fg2,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPad),
                sliver: SliverList.builder(
                  itemCount: s.catalogItems.length + (s.isLoadingMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index >= s.catalogItems.length) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        child: Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: p.accent,
                            ),
                          ),
                        ),
                      );
                    }
                    final item = s.catalogItems[index];
                    return AddonPosterCard(
                      item: item,
                      palette: p,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => AddonDetailScreen(
                            state: s,
                            item: item,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  final CfPalette palette;
  const _SkeletonCard({required this.palette});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(height: 158, color: palette.card2),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: palette.card2,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 14,
                        width: 150,
                        decoration: BoxDecoration(
                          color: palette.card2,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 10,
                        width: 96,
                        decoration: BoxDecoration(
                          color: palette.card2,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
