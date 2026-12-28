import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';

class SettingsGroup extends StatelessWidget {
  const SettingsGroup({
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
    final surfaceColor = useSubtleSurface ? PosColors.surfaceSubtle : PosColors.surfaceContainer;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (sectionHeader != null && sectionHeader.isNotEmpty) ...<Widget>[
          Padding(
            padding: const EdgeInsets.only(left: Spacing.md, right: Spacing.md, bottom: Spacing.sm),
            child: Semantics(
              header: true,
              child: Text(
                sectionHeader.toUpperCase(),
                style: PosTypography.labelSm.copyWith(
                  fontSize: 11,
                  letterSpacing: 0.6,
                  color: PosColors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
        DecoratedBox(
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: Radii.cardRadius,
            border: Border.all(color: PosColors.outlineVariant),
          ),
          child: ClipRRect(
            borderRadius: Radii.cardRadius,
            child: Material(
              color: Colors.transparent,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (var i = 0; i < children.length; i++) ...<Widget>[
                    if (i > 0)
                      const Divider(height: 1, thickness: 1, color: PosColors.outlineVariant),
                    children[i],
                  ],
                ],
              ),
            ),
          ),
        ),
        if (sectionFooter != null && sectionFooter.isNotEmpty) ...<Widget>[
          Padding(
            padding: const EdgeInsets.only(left: Spacing.md, right: Spacing.md, top: Spacing.sm),
            child: Text(
              sectionFooter,
              style: PosTypography.labelSm.copyWith(
                fontWeight: FontWeight.w400,
                color: PosColors.onSurfaceVariant,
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

class KeyValueRow extends StatelessWidget {
  const KeyValueRow({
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
    this.padding = const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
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
        ? PosTypography.monoSm.copyWith(
            color: PosColors.onSurface,
            fontFeatures: PosTypography.tabularFeatures,
          )
        : PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant);

    final rowBody = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _minRowHeight),
      child: Padding(
        padding: padding,
        child: Row(
          children: <Widget>[
            if (iconData != null) ...<Widget>[
              Icon(
                iconData,
                size: PosIconSize.lg,
                color: leadingIconColor ?? PosColors.onSurfaceVariant,
              ),
              const SizedBox(width: Spacing.md),
            ],
            Expanded(
              child: Text(
                label,
                style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
                maxLines: labelMaxLines,
                softWrap: labelSoftWrap,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (rowValue != null) ...<Widget>[
              const SizedBox(width: Spacing.md),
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
              const SizedBox(width: Spacing.sm),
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
