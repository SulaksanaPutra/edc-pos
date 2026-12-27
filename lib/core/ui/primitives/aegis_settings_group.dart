import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Grouped Apple-style list container with an optional 11sp uppercase section
/// header, hairline dividers, and optional footer caption.
class AegisSettingsGroup extends StatelessWidget {
  const AegisSettingsGroup({
    required this.children,
    this.header,
    this.footer,
    this.useSubtleSurface = false,
    this.margin,
    super.key,
  });

  final List<Widget> children;
  final String? header;
  final String? footer;
  final bool useSubtleSurface;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final sectionHeader = header;
    final sectionFooter = footer;
    final surfaceColor = useSubtleSurface
        ? AegisColors.surfaceSubtle
        : AegisColors.surfaceContainer;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (sectionHeader != null && sectionHeader.isNotEmpty) ...<Widget>[
          Padding(
            padding: const EdgeInsets.only(
              left: AegisSpacing.md,
              right: AegisSpacing.md,
              bottom: AegisSpacing.sm,
            ),
            child: Semantics(
              header: true,
              child: Text(
                sectionHeader.toUpperCase(),
                style: AegisTypography.labelSm.copyWith(
                  fontSize: 11,
                  letterSpacing: 0.6,
                  color: AegisColors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
        DecoratedBox(
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: AegisRadii.cardRadius,
            border: Border.all(color: AegisColors.outlineVariant),
          ),
          child: ClipRRect(
            borderRadius: AegisRadii.cardRadius,
            child: Material(
              color: Colors.transparent,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (var i = 0; i < children.length; i++) ...<Widget>[
                    if (i > 0)
                      const Divider(height: 1, thickness: 1, color: AegisColors.outlineVariant),
                    children[i],
                  ],
                ],
              ),
            ),
          ),
        ),
        if (sectionFooter != null && sectionFooter.isNotEmpty) ...<Widget>[
          Padding(
            padding: const EdgeInsets.only(
              left: AegisSpacing.md,
              right: AegisSpacing.md,
              top: AegisSpacing.sm,
            ),
            child: Text(
              sectionFooter,
              style: AegisTypography.labelSm.copyWith(
                fontWeight: FontWeight.w400,
                color: AegisColors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ],
    );

    final outerMargin = margin;
    if (outerMargin != null) {
      return Padding(padding: outerMargin, child: content);
    }
    return content;
  }
}

/// Structured key-value row designed for use inside [AegisSettingsGroup].
class AegisKeyValueRow extends StatelessWidget {
  const AegisKeyValueRow({
    required this.label,
    this.value,
    this.leadingIcon,
    this.leadingIconColor,
    this.isMonoValue = false,
    this.trailing,
    this.onTap,
    this.semanticLabel,
    this.labelMaxLines = 2,
    this.labelSoftWrap = true,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AegisSpacing.lg,
      vertical: AegisSpacing.md,
    ),
    super.key,
  });

  static const double _minRowHeight = 48;

  final String label;
  final String? value;
  final IconData? leadingIcon;
  final Color? leadingIconColor;
  final bool isMonoValue;
  final Widget? trailing;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final int labelMaxLines;
  final bool labelSoftWrap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final iconData = leadingIcon;
    final rowValue = value;
    final trailingWidget = trailing;
    final valueStyle = isMonoValue
        ? AegisTypography.monoSm.copyWith(
            color: AegisColors.onSurface,
            fontFeatures: AegisTypography.tabularFeatures,
          )
        : AegisTypography.labelMd.copyWith(color: AegisColors.onSurfaceVariant);

    final rowBody = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _minRowHeight),
      child: Padding(
        padding: padding,
        child: Row(
          children: <Widget>[
            if (iconData != null) ...<Widget>[
              Icon(iconData, size: 20, color: leadingIconColor ?? AegisColors.onSurfaceVariant),
              const SizedBox(width: AegisSpacing.md),
            ],
            Expanded(
              child: Text(
                label,
                style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurface),
                maxLines: labelMaxLines,
                softWrap: labelSoftWrap,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (rowValue != null) ...<Widget>[
              const SizedBox(width: AegisSpacing.md),
              Flexible(
                child: Text(
                  rowValue,
                  textAlign: TextAlign.end,
                  style: valueStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            if (trailingWidget != null) ...<Widget>[
              const SizedBox(width: AegisSpacing.sm),
              trailingWidget,
            ],
          ],
        ),
      ),
    );

    final tapCallback = onTap;
    if (tapCallback != null) {
      return Semantics(
        button: true,
        label: semanticLabel,
        child: InkWell(onTap: tapCallback, child: rowBody),
      );
    }

    return Semantics(label: semanticLabel, child: rowBody);
  }
}
