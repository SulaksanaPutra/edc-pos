import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/pos_haptics.dart';
import 'package:pos/core/ui/primitives/pos_pressable.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';

class CartTableItemView extends StatefulWidget {
  const CartTableItemView({
    required this.line,
    required this.imageUrl,
    required this.onTap,
    super.key,
  });

  final CartLineItem line;
  final String? imageUrl;
  final ValueChanged<Rect> onTap;

  @override
  State<CartTableItemView> createState() => _CartTableItemViewState();
}

class _CartTableItemViewState extends State<CartTableItemView> {
  static const double _firstDrop = 0.7;
  static const double _repeatDrop = 0.2;

  int _dropCount = 0;

  @override
  void didUpdateWidget(covariant CartTableItemView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.line.quantity > oldWidget.line.quantity) {
      _dropCount += 1;
    }
  }

  void _handleTap() {
    final box = context.findRenderObject();
    if (box is RenderBox) {
      PosHaptics.tap();
      widget.onTap(box.localToGlobal(Offset.zero) & box.size);
    }
  }

  @override
  Widget build(BuildContext context) {
    final line = widget.line;
    final itemName = context.strings.register.itemName(line.sku, line.name);
    final url = widget.imageUrl;
    final plain = _PlainItem(name: itemName);
    final picture = url == null
        ? plain
        : Image.network(
            url,
            fit: BoxFit.contain,
            alignment: Alignment.bottomCenter,
            gaplessPlayback: true,
            errorBuilder: (context, error, stackTrace) => plain,
          );
    final isFirstDrop = _dropCount == 0;
    final content = Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: <Widget>[
        const _ContactShadow(),
        if (MediaQuery.disableAnimationsOf(context))
          picture
        else
          TweenAnimationBuilder<double>(
            key: ValueKey<int>(_dropCount),
            tween: Tween<double>(begin: isFirstDrop ? _firstDrop : _repeatDrop, end: 0),
            duration: Motion.drawerEnter,
            curve: Curves.bounceOut,
            builder: (context, lift, child) =>
                FractionalTranslation(translation: Offset(0, -lift), child: child),
            child: picture,
          ),
      ],
    );
    return Theme(
      data: Theme.of(context).copyWith(
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
      ),
      child: PosPressable(
        semanticLabel: context.strings.common.quantityOf(itemName, line.quantity),
        onTap: _handleTap,
        child: content,
      ),
    );
  }
}

class _ContactShadow extends StatelessWidget {
  const _ContactShadow();

  @override
  Widget build(BuildContext context) => const CustomPaint(painter: _ContactShadowPainter());
}

class _ContactShadowPainter extends CustomPainter {
  const _ContactShadowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = PosColors.shadow.withValues(alpha: 0.6)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * 0.05);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.52, size.height - size.width * 0.06),
        width: size.width * 0.9,
        height: size.width * 0.26,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ContactShadowPainter oldDelegate) => false;
}

class _PlainItem extends StatelessWidget {
  const _PlainItem({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PosColors.surfaceContainer,
        borderRadius: Radii.smRadius,
        border: Border.all(color: PosColors.outline),
      ),
      child: Padding(
        padding: EdgeInsets.all(Spacing.xs),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Flexible(
              child: FittedBox(
                child: Icon(LucideIcons.ticket, size: PosIconSize.md, color: PosColors.primary),
              ),
            ),
            SizedBox(height: Spacing.xxs),
            Flexible(
              flex: 2,
              child: Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: PosTypography.labelSm.copyWith(color: PosColors.onSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
