import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// On web, uses Image.network (browser handles CORS natively).
/// On mobile/desktop, uses CachedNetworkImage for disk caching.
class AppNetworkImage extends StatelessWidget {
  final String imageUrl;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;
  final double? width;
  final double? height;

  const AppNetworkImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
    this.width,
    this.height,
  });

  Widget get _placeholder =>
      placeholder ??
      Container(
        color: AppColors.surfaceVariant,
        child: const Center(
          child: Icon(Icons.spa, size: 48, color: AppColors.border),
        ),
      );

  Widget get _error =>
      errorWidget ??
      Container(
        color: AppColors.surfaceVariant,
        child: const Center(
          child: Icon(Icons.spa, size: 48, color: AppColors.border),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) return _error;

    if (kIsWeb) {
      return Image.network(
        imageUrl,
        fit: fit,
        width: width,
        height: height,
        loadingBuilder: (_, child, progress) =>
            progress == null ? child : _placeholder,
        errorBuilder: (_, __, ___) => _error,
      );
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: fit,
      width: width,
      height: height,
      placeholder: (_, __) => _placeholder,
      errorWidget: (_, __, ___) => _error,
    );
  }
}
