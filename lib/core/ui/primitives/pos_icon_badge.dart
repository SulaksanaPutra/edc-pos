import 'package:flutter/material.dart';
import 'package:pos/core/theme/pos_palette.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';

enum IconBadgeTone {
  primarySoft,
  neutralSubtle,
  successSoft,
  warningSoft,
  criticalSoft,
  solidPrimary,
}

enum IconBadgeSize { sm, md, lg, xl, hero }

enum IconBadgeShape { rounded, circle }

@immutable
final class _IconBadgePalette {
  const _IconBadgePalette({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}

class PosIconBadge extends StatelessWidget {
  const PosIconBadge({
    super.key,
    this.icon,
    this.initials,
    this.tone = IconBadgeTone.primarySoft,
    this.size = IconBadgeSize.md,
    this.shape = IconBadgeShape.rounded,
    this.animate = false,
    this.loop = false,
    this.idleNudge = false,
    this.pulseRing = false,
    this.semanticLabel,
  }) : assert(icon != null || initials != null, 'Either icon or initials must be provided.');

  final IconData? icon;
  final String? initials;
  final IconBadgeTone tone;
  final IconBadgeSize size;
  final IconBadgeShape shape;
  final bool animate;
  final bool loop;
  final bool idleNudge;
  final bool pulseRing;
  final String? semanticLabel;

  _IconBadgePalette _paletteForTone(IconBadgeTone value, PosPalette posColors) {
    return switch (value) {
      IconBadgeTone.primarySoft => _IconBadgePalette(
        background: posColors.primaryContainer,
        foreground: posColors.onPrimaryContainer,
      ),
      IconBadgeTone.neutralSubtle => _IconBadgePalette(
        background: posColors.surfaceSubtle,
        foreground: posColors.onSurface,
      ),
      IconBadgeTone.successSoft => _IconBadgePalette(
        background: posColors.successContainer,
        foreground: posColors.onSuccessContainer,
      ),
      IconBadgeTone.warningSoft => _IconBadgePalette(
        background: posColors.warningContainer,
        foreground: posColors.onWarningContainer,
      ),
      IconBadgeTone.criticalSoft => _IconBadgePalette(
        background: posColors.errorContainer,
        foreground: posColors.onErrorContainer,
      ),
      IconBadgeTone.solidPrimary => _IconBadgePalette(
        background: posColors.primary,
        foreground: posColors.onPrimary,
      ),
    };
  }

  double _dimensionForSize(IconBadgeSize value) {
    return switch (value) {
      IconBadgeSize.sm => 36,
      IconBadgeSize.md => 44,
      IconBadgeSize.lg => 48,
      IconBadgeSize.xl => 64,
      IconBadgeSize.hero => 88,
    };
  }

  double _iconSizeForSize(IconBadgeSize value) {
    return switch (value) {
      IconBadgeSize.sm => PosIconSize.md,
      IconBadgeSize.md => PosIconSize.lg,
      IconBadgeSize.lg => PosIconSize.xl,
      IconBadgeSize.xl => PosIconSize.xxl,
      IconBadgeSize.hero => PosIconSize.hero,
    };
  }

  TextStyle _textStyleForSize(IconBadgeSize value) {
    return switch (value) {
      IconBadgeSize.sm => PosTypography.labelSm,
      IconBadgeSize.md => PosTypography.labelMd,
      IconBadgeSize.lg => PosTypography.labelLg,
      IconBadgeSize.xl => PosTypography.headlineMd,
      IconBadgeSize.hero => PosTypography.headlineLg,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteForTone(tone, context.posColors);
    final dimension = _dimensionForSize(size);
    final borderRadius = switch (shape) {
      IconBadgeShape.rounded => Radii.controlRadius,
      IconBadgeShape.circle => Radii.pillRadius,
    };
    final resolvedIcon = icon;
    final resolvedInitials = initials;

    final Widget content;
    if (resolvedIcon != null) {
      content = animate
          ? PosAnimatedIcon(
              resolvedIcon,
              size: _iconSizeForSize(size),
              color: palette.foreground,
              loop: loop,
              idleNudge: idleNudge,
            )
          : Icon(resolvedIcon, size: _iconSizeForSize(size), color: palette.foreground);
    } else {
      content = Text(
        resolvedInitials ?? '',
        maxLines: 1,
        overflow: TextOverflow.clip,
        style: _textStyleForSize(
          size,
        ).copyWith(color: palette.foreground, fontWeight: FontWeight.w600),
      );
    }

    final Widget baseBadge = SizedBox(
      width: dimension,
      height: dimension,
      child: DecoratedBox(
        decoration: BoxDecoration(color: palette.background, borderRadius: borderRadius),
        child: Center(child: content),
      ),
    );

    final badge = pulseRing
        ? _PulseRingOverlay(
            dimension: dimension,
            color: palette.foreground,
            borderRadius: borderRadius,
            loop: loop,
            child: baseBadge,
          )
        : baseBadge;

    final label = semanticLabel;
    if (label == null) {
      return badge;
    }

    return Semantics(label: label, excludeSemantics: true, child: badge);
  }
}

class _PulseRingOverlay extends StatefulWidget {
  const _PulseRingOverlay({
    required this.dimension,
    required this.color,
    required this.borderRadius,
    required this.loop,
    required this.child,
  });

  final double dimension;
  final Color color;
  final BorderRadius borderRadius;
  final bool loop;
  final Widget child;

  @override
  State<_PulseRingOverlay> createState() => _PulseRingOverlayState();
}

class _PulseRingOverlayState extends State<_PulseRingOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.loop ? 1600 : 1100),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant _PulseRingOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loop != widget.loop) {
      _controller.duration = Duration(milliseconds: widget.loop ? 1600 : 1100);
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final disabled = MediaQuery.disableAnimationsOf(context) || !TickerMode.of(context);
    if (disabled) {
      _controller
        ..stop()
        ..reset();
      return;
    }
    if (widget.loop) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disabled = MediaQuery.disableAnimationsOf(context) || !TickerMode.of(context);
    if (disabled) {
      return widget.child;
    }

    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: <Widget>[
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            if (t <= 0 || t >= 1) {
              return const SizedBox.shrink();
            }
            final scale = 1 + t * 0.42;
            final alpha = (1 - t) * 0.28;
            return IgnorePointer(
              child: Transform.scale(
                scale: scale,
                child: SizedBox(
                  width: widget.dimension,
                  height: widget.dimension,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: widget.borderRadius,
                      border: Border.all(color: widget.color.withValues(alpha: alpha), width: 2),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        widget.child,
      ],
    );
  }
}
