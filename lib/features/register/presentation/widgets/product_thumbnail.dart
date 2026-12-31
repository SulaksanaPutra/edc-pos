import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';

class ProductThumbnail extends StatelessWidget {
  const ProductThumbnail({super.key, this.url, this.placeholder = const _DefaultThumbnail()});

  final String? url;
  final Widget placeholder;

  @override
  Widget build(BuildContext context) {
    final trimmed = url?.trim();
    final hasUrl = trimmed != null && trimmed.isNotEmpty;

    if (!hasUrl) {
      return placeholder;
    }

    return Image.network(
      trimmed,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => placeholder,
      loadingBuilder: (context, child, progress) {
        if (progress == null) {
          return child;
        }
        return placeholder;
      },
    );
  }
}

class _DefaultThumbnail extends StatelessWidget {
  const _DefaultThumbnail();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: PosColors.surfaceSubtle,
      child: Center(
        child: Icon(LucideIcons.image, size: PosIconSize.xl, color: PosColors.onSurfaceVariant),
      ),
    );
  }
}
