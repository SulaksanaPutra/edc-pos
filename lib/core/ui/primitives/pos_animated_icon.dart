import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:not_static_icons/not_static_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_animated_vectors.dart';

class PosAnimatedIcon extends StatefulWidget {
  const PosAnimatedIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.strokeWidth = 2,
    this.loop = false,
    this.autoPlay = true,
    this.idleNudge = false,
    this.entranceDelay,
    this.semanticLabel,
  });

  final IconData icon;
  final double? size;
  final Color? color;
  final double strokeWidth;
  final bool loop;
  final bool autoPlay;
  final bool idleNudge;
  final Duration? entranceDelay;
  final String? semanticLabel;

  double get _size => size ?? PosIconSize.xl;

  @override
  State<PosAnimatedIcon> createState() => _PosAnimatedIconState();
}

class _PosAnimatedIconState extends State<PosAnimatedIcon> with SingleTickerProviderStateMixin {
  static const Duration _idleNudgePause = Duration(milliseconds: 4368);
  static const Duration _idleNudgeDuration = Duration(milliseconds: 832);

  final AnimatedIconController _controller = AnimatedIconController();
  late final AnimationController _nudgeController;
  Timer? _delayTimer;
  Timer? _nudgeTimer;

  @override
  void initState() {
    super.initState();
    _nudgeController = AnimationController(vsync: this, duration: _idleNudgeDuration)
      ..addStatusListener(_handleNudgeStatus);
    _schedulePlay();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncIdleNudge();
  }

  @override
  void didUpdateWidget(covariant PosAnimatedIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.idleNudge != widget.idleNudge || oldWidget.loop != widget.loop) {
      _syncIdleNudge();
    }
    if (oldWidget.icon != widget.icon ||
        oldWidget.loop != widget.loop ||
        oldWidget.autoPlay != widget.autoPlay) {
      _delayTimer?.cancel();
      if (widget.autoPlay) {
        _schedulePlay(skipDelay: oldWidget.icon != widget.icon);
      } else {
        _controller.stop();
      }
    }
  }

  void _handleNudgeStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) {
      return;
    }
    _nudgeController.reset();
    _scheduleIdleNudge();
  }

  void _scheduleIdleNudge() {
    _nudgeTimer?.cancel();
    _nudgeTimer = Timer(_idleNudgePause, () {
      if (!mounted) {
        return;
      }
      final animationsDisabled = MediaQuery.disableAnimationsOf(context) || !TickerMode.of(context);
      if (!widget.idleNudge || widget.loop || animationsDisabled) {
        return;
      }
      _nudgeController.forward(from: 0);
    });
  }

  void _syncIdleNudge() {
    final animationsDisabled = MediaQuery.disableAnimationsOf(context) || !TickerMode.of(context);
    final shouldNudge = widget.idleNudge && !widget.loop && !animationsDisabled;
    if (shouldNudge) {
      if (!_nudgeController.isAnimating && _nudgeTimer == null) {
        _scheduleIdleNudge();
      }
    } else {
      _nudgeTimer?.cancel();
      _nudgeTimer = null;
      if (_nudgeController.isAnimating || _nudgeController.value != 0) {
        _nudgeController
          ..stop()
          ..reset();
      }
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _nudgeTimer?.cancel();
    _nudgeController
      ..removeStatusListener(_handleNudgeStatus)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  void _schedulePlay({bool skipDelay = false}) {
    if (!widget.autoPlay) {
      return;
    }
    final delay = skipDelay
        ? Duration.zero
        : widget.entranceDelay ?? (widget.loop ? Duration.zero : Motion.surfaceEnter);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (MediaQuery.disableAnimationsOf(context) || !TickerMode.of(context)) {
        return;
      }
      if (delay <= Duration.zero) {
        _controller.animate();
        return;
      }
      _delayTimer?.cancel();
      _delayTimer = Timer(delay, () {
        if (!mounted) {
          return;
        }
        if (MediaQuery.disableAnimationsOf(context) || !TickerMode.of(context)) {
          return;
        }
        _controller.animate();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final resolvedColor = widget.color ?? IconTheme.of(context).color ?? PosColors.onSurface;
    final animationsDisabled = MediaQuery.disableAnimationsOf(context) || !TickerMode.of(context);
    final effectiveLoop = widget.loop && !animationsDisabled;

    Widget vector = AnimatedSwitcher(
      duration: animationsDisabled ? Duration.zero : Motion.stateChange,
      switchInCurve: Motion.stateChangeCurve,
      switchOutCurve: Motion.stateChangeCurve,
      child: _AnimatedVector(
        icon: widget.icon,
        size: widget._size,
        strokeWidth: widget.strokeWidth,
        color: resolvedColor,
        loop: effectiveLoop,
        controller: _controller,
      ),
    );
    if (widget.idleNudge && !widget.loop && !animationsDisabled) {
      vector = AnimatedBuilder(
        animation: _nudgeController,
        builder: (context, child) {
          final content = child ?? const SizedBox.shrink();
          if (!_nudgeController.isAnimating) {
            return content;
          }
          final t = _nudgeController.value;
          final decay = 1 - t * 0.35;
          final wobble = math.sin(t * math.pi * 5) * decay;
          final hop = -math.sin(t * math.pi) * 4.5;
          final scale = 1 + math.sin(t * math.pi) * 0.08;
          return Transform.translate(
            offset: Offset(wobble * 2.2, hop),
            child: Transform.rotate(
              angle: wobble * 0.16,
              child: Transform.scale(scale: scale, child: content),
            ),
          );
        },
        child: vector,
      );
    }
    final label = widget.semanticLabel;
    if (label == null) {
      return vector;
    }
    return Semantics(label: label, excludeSemantics: true, child: vector);
  }
}

class _AnimatedVector extends StatelessWidget {
  const _AnimatedVector({
    required this.icon,
    required this.size,
    required this.strokeWidth,
    required this.color,
    required this.loop,
    required this.controller,
  });

  final IconData icon;
  final double size;
  final double strokeWidth;
  final Color color;
  final bool loop;
  final AnimatedIconController controller;

  @override
  Widget build(BuildContext context) {
    final iconKey = ValueKey<String>('${icon.codePoint}-$loop');

    if (icon == LucideIcons.circleCheck) {
      return CircleCheckDrawIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        infiniteLoop: loop,
        controller: controller,
      );
    }
    if (icon == LucideIcons.nfc) {
      return NfcVectorIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        infiniteLoop: loop,
        controller: controller,
      );
    }
    if (icon == LucideIcons.cpu) {
      return CpuIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        interactive: false,
        infiniteLoop: loop,
        animationDuration: const Duration(milliseconds: 1100),
        controller: controller,
      );
    }
    if (icon == LucideIcons.clock) {
      return Clock2Icon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        interactive: false,
        infiniteLoop: loop,
        animationDuration: const Duration(milliseconds: 1400),
        controller: controller,
      );
    }
    if (icon == LucideIcons.triangleAlert) {
      return TriangleAlertVectorIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        infiniteLoop: loop,
        controller: controller,
      );
    }
    if (icon == LucideIcons.layers) {
      return LayersIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        interactive: false,
        infiniteLoop: loop,
        animationDuration: const Duration(milliseconds: 900),
        controller: controller,
      );
    }
    if (icon == LucideIcons.cloudUpload) {
      return CloudUploadIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        interactive: false,
        infiniteLoop: loop,
        animationDuration: const Duration(milliseconds: 1200),
        controller: controller,
      );
    }
    if (icon == LucideIcons.hourglass) {
      return HourglassIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        interactive: false,
        infiniteLoop: loop,
        animationDuration: const Duration(milliseconds: 1400),
        controller: controller,
      );
    }
    if (icon == LucideIcons.shieldAlert) {
      return ShieldAlertVectorIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        infiniteLoop: loop,
        controller: controller,
      );
    }
    if (icon == LucideIcons.headset) {
      return HeadsetIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        interactive: false,
        infiniteLoop: loop,
        animationDuration: const Duration(milliseconds: 1200),
        controller: controller,
      );
    }
    if (icon == LucideIcons.scanQrCode) {
      return ScanQrCodeVectorIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        infiniteLoop: loop,
        controller: controller,
      );
    }
    if (icon == LucideIcons.shoppingCart) {
      return ShoppingCartVectorIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        infiniteLoop: loop,
        controller: controller,
      );
    }
    if (icon == LucideIcons.searchX) {
      return SearchXVectorIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        infiniteLoop: loop,
        controller: controller,
      );
    }
    if (icon == LucideIcons.shoppingBag) {
      return ShoppingBagVectorIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        infiniteLoop: loop,
        controller: controller,
      );
    }
    if (icon == LucideIcons.circlePause) {
      return CirclePauseIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        interactive: false,
        infiniteLoop: loop,
        animationDuration: const Duration(milliseconds: 900),
        controller: controller,
      );
    }
    if (icon == LucideIcons.lock) {
      return LockIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        interactive: false,
        infiniteLoop: loop,
        animationDuration: const Duration(milliseconds: 2600),
        controller: controller,
      );
    }
    if (icon == LucideIcons.timerOff) {
      return TimerOffVectorIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        infiniteLoop: loop,
        controller: controller,
      );
    }
    if (icon == LucideIcons.cloudOff) {
      return CloudOffIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        interactive: false,
        infiniteLoop: loop,
        animationDuration: const Duration(milliseconds: 1200),
        controller: controller,
      );
    }
    if (icon == LucideIcons.cameraOff) {
      return CameraOffIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        interactive: false,
        infiniteLoop: loop,
        animationDuration: const Duration(milliseconds: 950),
        controller: controller,
      );
    }
    if (icon == LucideIcons.videoOff) {
      return VideoOffVectorIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        infiniteLoop: loop,
        controller: controller,
      );
    }
    if (icon == LucideIcons.circleAlert) {
      return CircleAlertIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        interactive: false,
        infiniteLoop: loop,
        animationDuration: const Duration(milliseconds: 950),
        controller: controller,
      );
    }
    if (icon == LucideIcons.info) {
      return InfoIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        interactive: false,
        infiniteLoop: loop,
        animationDuration: const Duration(milliseconds: 950),
        controller: controller,
      );
    }
    if (icon == LucideIcons.loaderCircle) {
      return LoaderCircleIcon(
        key: iconKey,
        size: size,
        color: color,
        strokeWidth: strokeWidth,
        interactive: false,
        infiniteLoop: loop,
        animationDuration: const Duration(milliseconds: 900),
        controller: controller,
      );
    }

    return Icon(icon, size: size, color: color);
  }
}
