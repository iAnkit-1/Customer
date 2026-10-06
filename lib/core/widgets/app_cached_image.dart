import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/core/theme/app_theme.dart';

class AppCachedImage extends StatelessWidget {
  final String? imageUrl;
  final BoxFit fit;
  final double? width;
  final double? height;
  final int? memCacheWidth;
  final int? memCacheHeight;
  final Widget? placeholder;
  final Widget? errorWidget;
  final BorderRadius? borderRadius;

  const AppCachedImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.memCacheWidth,
    this.memCacheHeight,
    this.placeholder,
    this.errorWidget,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    Widget content;

    if (imageUrl == null || imageUrl!.trim().isEmpty) {
      content = _buildDefaultFallback();
    } else {
      final img = imageUrl!.trim();
      if (img.startsWith('assets/')) {
        content = Image.asset(
          img,
          fit: fit,
          width: width,
          height: height,
          errorBuilder: (context, error, stackTrace) => _buildDefaultFallback(),
        );
      } else if (img.startsWith('data:image')) {
        try {
          content = Image.memory(
            base64Decode(img.split(',').last),
            fit: fit,
            width: width,
            height: height,
            errorBuilder: (context, error, stackTrace) => _buildDefaultFallback(),
          );
        } catch (_) {
          content = _buildDefaultFallback();
        }
      } else {
        final resolvedUrl = ApiService.resolveImageUrl(img);
        if (resolvedUrl.isEmpty || (!resolvedUrl.startsWith('http://') && !resolvedUrl.startsWith('https://'))) {
          content = _buildDefaultFallback();
        } else {
          content = CachedNetworkImage(
            imageUrl: resolvedUrl,
            fit: fit,
            width: width,
            height: height,
            memCacheWidth: memCacheWidth ?? 600,
            memCacheHeight: memCacheHeight ?? 600,
            fadeInDuration: const Duration(milliseconds: 120),
            fadeOutDuration: const Duration(milliseconds: 120),
            placeholder: (context, url) =>
                placeholder ??
                Container(
                  width: width,
                  height: height,
                  color: const Color(0xFFF6F6F6),
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.0,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppTheme.primaryColor.withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                  ),
                ),
            errorWidget: (context, url, error) =>
                errorWidget ?? _buildDefaultFallback(),
          );
        }
      }
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: content,
      );
    }

    return content;
  }

  Widget _buildDefaultFallback() {
    if (errorWidget != null) return errorWidget!;
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFFFF0F5),
      child: const Center(
        child: Icon(
          Icons.local_florist_rounded,
          color: AppTheme.primaryColor,
          size: 28,
        ),
      ),
    );
  }
}
