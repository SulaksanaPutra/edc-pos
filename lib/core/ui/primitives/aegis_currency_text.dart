import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/domain/financial/idr_formatter.dart';
import 'package:flutter/material.dart';

/// Pure UI Indonesian Rupiah currency label backed by [IdrFormatter].
///
/// Accepts strictly compile-time `int` [amountMinor] values (rejecting
/// `double`/`num` per FIN-01) and enforces `FontFeature.tabularFigures()`
/// per TOK-04.
class AegisCurrencyText extends StatelessWidget {
  const AegisCurrencyText({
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

  /// Integer minor-unit amount in IDR (for example `163836` -> `Rp 163.836`).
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
    final baseStyle = style ?? AegisTypography.bodyMd;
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
