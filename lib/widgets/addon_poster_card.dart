import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/addon_models.dart';
import 'edition_badge.dart';

/// Compact poster card matching `craftforge_try.html` (110px banner + logo/meta/Lihat).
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
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.line, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 112,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (banner != null && banner.isNotEmpty)
                    CachedNetworkImage(
                      imageUrl: banner,
                      fit: BoxFit.cover,
                      placeholder: (_, _) => Container(color: p.card2),
                      errorWidget: (_, _, _) => _FallbackBanner(palette: p),
                    )
                  else
                    _FallbackBanner(palette: p),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.16),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.36),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 9,
                    left: 9,
                    right: 9,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        EditionBadge(
                          edition: item.edition,
                          palette: p,
                          onOverlay: true,
                        ),
                        Flexible(
                          child: OverlayMetaPill(
                            text: '${item.displayLoaders.take(2).join(' / ')}${item.displayLoaders.length > 2 ? '+' : ''} • ${item.versionBadge}',
                            isLight: p.isLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: p.card2,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: p.line),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: (item.logoUrl != null && item.logoUrl!.isNotEmpty)
                        ? CachedNetworkImage(
                            imageUrl: item.logoUrl!,
                            fit: BoxFit.cover,
                            placeholder: (_, _) => const SizedBox.shrink(),
                            errorWidget: (_, _, _) => Icon(
                              Icons.extension_rounded,
                              color: p.fg3,
                              size: 20,
                            ),
                          )
                        : Icon(
                            Icons.extension_rounded,
                            color: p.fg3,
                            size: 20,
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
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${item.author} • ${item.formattedDownloads} • $fileSize',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.fg3,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5.5,
                    ),
                    decoration: BoxDecoration(
                      color: p.accentSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Lihat',
                      style: TextStyle(
                        color: p.accent,
                        fontSize: 11.5,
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
      child: Icon(Icons.layers_rounded, color: palette.fg3, size: 32),
    );
  }
}
