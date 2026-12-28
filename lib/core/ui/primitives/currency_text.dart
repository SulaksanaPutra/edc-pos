import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/domain/financial/idr_formatter.dart';

class CurrencyText extends StatelessWidget {
  const CurrencyText({
    required this.amountMinor,
    super.key,
    this.style,
    this.color,
    this.showPlusSign = false,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.semanticLabel,
  });

  final int amountMinor;
  final TextStyle? style;
  final Color? color;
  final bool showPlusSign;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? PosTypography.bodyMd;
    final existingFeatures = baseStyle.fontFeatures ?? const <FontFeature>[];
    final hasTabular = existingFeatures.contains(const FontFeature.tabularFigures());
    final tabularFeatures = hasTabular
        ? existingFeatures
        : <FontFeature>[...existingFeatures, const FontFeature.tabularFigures()];
    final effectiveStyle = baseStyle.copyWith(
      color: color ?? baseStyle.color,
      fontFeatures: tabularFeatures,
    );
    final formatted = IdrFormatter.format(amountMinor, showPlusSign: showPlusSign);

    return Text(
      formatted,
      style: effectiveStyle,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
      semanticsLabel: semanticLabel,
    );
  }
}
