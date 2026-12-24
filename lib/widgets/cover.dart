import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:delta_sound/theme/app_colors.dart';

/// Square artwork with a music-note placeholder when no image is available.
class Cover extends StatelessWidget {
  const Cover({
    super.key,
    required this.url,
    this.size = 48,
    this.radius = 4,
  });

  final String url;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.surfaceHighlight,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(Icons.music_note, color: AppColors.textSecondary, size: size * 0.5),
    );

    if (url.isEmpty) return placeholder;

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: CachedNetworkImage(
        imageUrl: url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (_, __) => placeholder,
        errorWidget: (_, __, ___) => placeholder,
      ),
    );
  }
}
