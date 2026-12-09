import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/utill/images.dart';

class CustomImageWidget extends StatelessWidget {
  final String image;
  final double? height;
  final double? width;
  final BoxFit? fit;
  final String? placeholder;
  const CustomImageWidget({
    super.key,
    required this.image,
    this.height,
    this.width,
    this.fit = BoxFit.cover,
    this.placeholder = Images.placeholder,
  });

  @override
  Widget build(BuildContext context) {
    final String cleanUrl = image.trim();
    final String assetPlaceholder = placeholder ?? Images.placeholder;

    // Short-circuit empty or stringified 'null' URLs before hitting network/cache.
    if (cleanUrl.isEmpty ||
        cleanUrl.toLowerCase() == 'null' ||
        (!cleanUrl.startsWith('http://') && !cleanUrl.startsWith('https://'))) {
      return Image.asset(
        assetPlaceholder,
        height: height,
        width: width,
        fit: fit ?? BoxFit.cover,
      );
    }

    return CachedNetworkImage(
      placeholder: (context, url) => Image.asset(
        assetPlaceholder,
        height: height,
        width: width,
        fit: BoxFit.cover,
      ),
      imageUrl: cleanUrl,
      fit: fit ?? BoxFit.cover,
      height: height,
      width: width,
      memCacheWidth: _memCacheWidth(context),
      fadeInDuration: const Duration(milliseconds: 200),
      fadeOutDuration: const Duration(milliseconds: 120),
      errorWidget: (c, o, s) => Image.asset(
        assetPlaceholder,
        height: height,
        width: width,
        fit: BoxFit.cover,
      ),
    );
  }

  /// Decodes the image at (roughly) the size it is drawn at instead of the full
  /// source resolution, so list thumbnails don't hold multi-megabyte bitmaps in
  /// GPU RAM. When [width] is omitted, falls back to a sensible viewport-capped
  /// decode width (max 720px) to prevent OOM across 9,892+ pharmacy SKUs.
  int _memCacheWidth(BuildContext context) {
    final double devicePixelRatio =
        MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
    final double? w = width;
    if (w != null && w.isFinite && w > 0) {
      final double h = (height != null && height!.isFinite) ? height! : 0;
      return (math.max(w, h) * devicePixelRatio).round().clamp(120, 1080);
    }
    final double? h = height;
    if (h != null && h.isFinite && h > 0) {
      return (h * devicePixelRatio).round().clamp(120, 800);
    }
    final double screenW = MediaQuery.maybeSizeOf(context)?.width ?? 360.0;
    return (screenW * devicePixelRatio).round().clamp(300, 720);
  }
}
