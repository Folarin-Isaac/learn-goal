import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:lengoal/core/core.dart';
import 'package:lengoal/features/classes/presentation/models/class_summary.dart';

class ClassThumbnail extends StatelessWidget {
  const new({
    required this.item,
    this.showFavorite = false,
    this.onFavoriteTap,
    this.playBadgeAlignment = Alignment.center,
    super.key,
  });

  final ClassSummary item;
  final bool showFavorite;
  final VoidCallback? onFavoriteTap;
  final Alignment playBadgeAlignment;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.r12),
            child: ClassCover(item: item),
          ),
        ),
        Positioned.fill(
          child: Align(
            alignment: playBadgeAlignment,
            child: Padding(
              padding: playBadgeAlignment == Alignment.center
                  ? EdgeInsets.zero
                  : const EdgeInsets.all(AppSpacing.s8),
              child: const _PlayBadge(),
            ),
          ),
        ),
        if (showFavorite)
          Positioned(
            right: AppSpacing.s8,
            bottom: AppSpacing.s8,
            child: GestureDetector(
              onTap: onFavoriteTap == null
                  ? null
                  : () {
                      AppHaptics.selection();
                      onFavoriteTap!();
                    },
              child: _FavoriteBadge(isFavorite: item.isFavorite),
            ),
          ),
      ],
    );
  }
}

class ClassCover extends StatelessWidget {
  const new({required this.item, super.key});

  final ClassSummary item;

  @override
  Widget build(BuildContext context) {
    final pattern = item.coverPattern;
    if (pattern != null) {
      return _PatternCover(pattern: pattern, photoUrl: item.coverPhotoUrl);
    }
    final imageUrl = item.imageUrl;
    return ColoredBox(
      color: item.thumbnailColor,
      child: imageUrl == null
          ? const SizedBox.expand()
          : LayoutBuilder(
              builder: (context, constraints) {
                final pixelRatio = MediaQuery.devicePixelRatioOf(context);
                final width = constraints.maxWidth;
                return CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.cover,
                  alignment: item.alignImageTop
                      ? Alignment.topCenter
                      : Alignment.center,
                  width: double.infinity,
                  height: double.infinity,
                  memCacheWidth: width.isFinite
                      ? (width * pixelRatio).round()
                      : null,
                  fadeInDuration: AppMotion.base,
                  errorWidget: (context, url, error) => const SizedBox.expand(),
                );
              },
            ),
    );
  }
}

class _PatternCover extends StatelessWidget {
  const new({required this.pattern, this.photoUrl});

  final ClassCoverPattern pattern;
  final String? photoUrl;

  static const double _heightShare = 0.92;
  static const double _widthShare = 0.9;

  AssetGenImage get _asset => switch (pattern) {
    ClassCoverPattern.blue => Assets.images.classCoverPatternBlue,
    ClassCoverPattern.green => Assets.images.classCoverPatternGreen,
    ClassCoverPattern.pink => Assets.images.classCoverPatternPink,
    ClassCoverPattern.yellow => Assets.images.classCoverPatternYellow,
  };

  @override
  Widget build(BuildContext context) {
    final url = photoUrl;
    return ColoredBox(
      color: Colors.white,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _asset.image(fit: BoxFit.cover),
          LayoutBuilder(
            builder: (context, constraints) {
              final diameter = math.min(
                constraints.maxHeight * _heightShare,
                constraints.maxWidth * _widthShare,
              );
              if (!diameter.isFinite || diameter <= 0) {
                return const SizedBox.shrink();
              }
              final placeholder = _PhotoPlaceholder(diameter: diameter);
              if (url == null) return Center(child: placeholder);
              final pixelRatio = MediaQuery.devicePixelRatioOf(context);
              return Center(
                child: ClipOval(
                  child: CachedNetworkImage(
                    imageUrl: url,
                    width: diameter,
                    height: diameter,
                    fit: BoxFit.cover,
                    memCacheWidth: (diameter * pixelRatio).round(),
                    fadeInDuration: AppMotion.base,
                    errorWidget: (context, url, error) => placeholder,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const new({required this.diameter});

  final double diameter;

  static const double _iconShare = 0.6;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.panelGray,
      ),
      child: Icon(
        Icons.person_rounded,
        size: diameter * _iconShare,
        color: AppColors.borderGray200,
      ),
    );
  }
}

class _PlayBadge extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return Assets.icons.playIcon.svg(width: 32, height: 32);
  }
}

class _FavoriteBadge extends StatelessWidget {
  const new({required this.isFavorite});

  final bool isFavorite;

  @override
  Widget build(BuildContext context) {
    final icon = isFavorite
        ? Assets.icons.favoriteFilledIcon
        : Assets.icons.favoriteOutlineIcon;
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
      ),
      child: icon.svg(width: 14, height: 13),
    );
  }
}
