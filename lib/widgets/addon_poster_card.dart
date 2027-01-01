import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/addon_models.dart';
import 'edition_badge.dart';

class AddonPosterCard extends StatelessWidget {
  final AddonItem item;
  final CfPalette palette;
  final VoidCallback onTap;

  const AddonPosterCard({
    super.key,
    required this.item,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final banner = item.bannerUrl ?? item.logoUrl;
    final fileSize = item.latestFile != null
        ? item.latestFile!.formattedSize
        : '—';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.line, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top poster image with floating edition + loader/version pills
            SizedBox(
              height: 158,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (banner != null && banner.isNotEmpty)
                    CachedNetworkImage(
                      imageUrl: banner,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: p.card2),
                      errorWidget: (_, __, ___) => _FallbackBanner(palette: p),
                    )
                  else
                    _FallbackBanner(palette: p),
                  // Subtle bottom scrim for depth
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.14),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.48),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: EditionBadge(edition: item.edition, palette: p),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OverlayMetaPill(text: item.typeBadge, isLight: p.isLight),
                        const SizedBox(width: 5),
                        OverlayMetaPill(
                          text: item.versionBadge,
                          isLight: p.isLight,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Bottom row: logo + title/author/stats + Lihat button
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 13),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: p.card2,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.line),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: (item.logoUrl != null && item.logoUrl!.isNotEmpty)
                        ? CachedNetworkImage(
                            imageUrl: item.logoUrl!,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => const SizedBox.shrink(),
                            errorWidget: (_, __, ___) => Icon(
                              Icons.extension_rounded,
                              color: p.fg3,
                              size: 22,
                            ),
                          )
                        : Icon(
                            Icons.extension_rounded,
                            color: p.fg3,
                            size: 22,
                          ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.fg,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.25,
                          ),
                        ),
                        const SizedBox(height: 2.5),
                        Text(
                          'oleh ${item.author}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.fg2,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${item.formattedDownloads} muat turun  •  $fileSize',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.fg3,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: p.accent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Lihat',
                      style: TextStyle(
                        color: p.onAccent,
                        fontSize: 12.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FallbackBanner extends StatelessWidget {
  final CfPalette palette;
  const _FallbackBanner({required this.palette});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: palette.card2,
      alignment: Alignment.center,
      child: Icon(Icons.layers_rounded, color: palette.fg3, size: 38),
    );
  }
}
