import 'package:flutter/material.dart';

import '../models/reading_entry.dart';
import '../theme/app_theme.dart';

/// Book cover with 4px rounded corners, subtle physical shadow, colored spine
/// fallback, and LanjutBaca signature sticky index tab ("Tab tempel") protruding
/// from the right side when the book is saved to a shelf.
class LanjutBacaBookCover extends StatelessWidget {
  const LanjutBacaBookCover({
    super.key,
    required this.title,
    this.coverUrl,
    this.status,
    this.width = 62,
    this.height = 88,
    this.showCoverImage = true,
  });

  final String title;
  final String? coverUrl;
  final ReadingStatus? status;
  final double width;
  final double height;
  final bool showCoverImage;

  static const _spinePalette = <Color>[
    Color(0xFF8470FF), // lilac indigo
    Color(0xFF00B589), // tab green
    Color(0xFFFF4D7D), // tab pink
    Color(0xFFC0B9DC), // soft lavender
    Color(0xFF5B3DF5), // nila
  ];

  static const _coverBodyPalette = <Color>[
    Color(0xFF282546),
    Color(0xFF393463),
    Color(0xFF474173),
    Color(0xFF242140),
  ];

  @override
  Widget build(BuildContext context) {
    final hash = title.codeUnits.fold<int>(0, (acc, c) => acc + c * 31);
    final spineColor = _spinePalette[hash % _spinePalette.length];
    final bodyColor = _coverBodyPalette[(hash ~/ 7) % _coverBodyPalette.length];

    final tabOverhang = status != null ? (width >= 90 ? 8.0 : 5.0) : 0.0;
    final tabWidth = _tabWidthForStatus(status, width);
    final tabHeight = (height * 0.14).clamp(10.0, 15.0);

    Widget stylizedCover() {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: bodyColor,
          borderRadius: BorderRadius.circular(AppRadii.cover),
        ),
        child: Stack(
          children: [
            // Colored spine strip on left
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: (width * 0.1).clamp(4.0, 8.0),
              child: Container(
                decoration: BoxDecoration(
                  color: spineColor,
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(AppRadii.cover),
                  ),
                ),
              ),
            ),
            // Decorative book label lines
            if (width >= 60) ...[
              Positioned(
                left: width * 0.22,
                top: height * 0.20,
                right: width * 0.20,
                height: (height * 0.045).clamp(3.0, 5.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.26),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: width * 0.22,
                top: height * 0.30,
                right: width * 0.38,
                height: (height * 0.04).clamp(2.5, 4.5),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    final hasUrl =
        showCoverImage && coverUrl != null && coverUrl!.trim().isNotEmpty;

    return SizedBox(
      width: width + tabOverhang,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Book shadow + cover surface
          Positioned(
            left: 0,
            top: 0,
            child: Container(
              width: width,
              height: height,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadii.cover),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.tinta.withValues(alpha: 0.16),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.cover),
                child: hasUrl
                    ? Image.network(
                        coverUrl!,
                        width: width,
                        height: height,
                        fit: BoxFit.cover,
                        cacheWidth: (width * 2).round(),
                        errorBuilder: (_, _, _) => stylizedCover(),
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return stylizedCover();
                        },
                      )
                    : stylizedCover(),
              ),
            ),
          ),
          // Signature Sticky Index Tab (Tab tempel)
          if (status != null)
            Positioned(
              right: 0,
              top: height * 0.16,
              child: Container(
                key: Key('sticky_tab_${status!.value}'),
                width: tabWidth,
                height: tabHeight,
                decoration: BoxDecoration(
                  color: AppColors.forStatus(status!),
                  borderRadius: BorderRadius.circular(3.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.tinta.withValues(alpha: 0.16),
                      blurRadius: 4,
                      offset: const Offset(0, 1.5),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  double _tabWidthForStatus(ReadingStatus? status, double coverWidth) {
    final scale = (coverWidth / 64).clamp(0.75, 1.5);
    switch (status) {
      case ReadingStatus.wantToRead:
        return 22 * scale;
      case ReadingStatus.reading:
        return 26 * scale;
      case ReadingStatus.finished:
        return 20 * scale;
      case null:
        return 0;
    }
  }
}
