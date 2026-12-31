import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const AccessibilityGuideline posTextContrastGuideline = ScaledTextContrastGuideline();

typedef _Capture = ({ByteData pixels, int width, int height});

final class ScaledTextContrastGuideline extends MinimumTextContrastGuideline {
  const ScaledTextContrastGuideline();

  static const double _scale = 4;
  static const double _tolerance = 0.01;

  @override
  Future<Evaluation> evaluate(WidgetTester tester) async {
    var result = const Evaluation.pass();
    for (final renderView in tester.binding.renderViews) {
      final layer = renderView.debugLayer! as OffsetLayer;
      final root = renderView.owner!.semanticsOwner!.rootSemanticsNode!;
      final capture = await tester.binding.runAsync<_Capture>(() async {
        final image = await layer.toImage(
          renderView.paintBounds,
          pixelRatio: _scale / renderView.flutterView.devicePixelRatio,
        );
        final pixels = await image.toByteData();
        final captured = (pixels: pixels!, width: image.width, height: image.height);
        image.dispose();
        return captured;
      });
      result += _evaluateNode(root, renderView, capture!);
    }
    return result;
  }

  Evaluation _evaluateNode(SemanticsNode node, RenderView renderView, _Capture capture) {
    var result = const Evaluation.pass();
    final data = node.getSemanticsData();
    final flags = data.flagsCollection;
    final isDisabled = flags.hasEnabledState && !flags.isEnabled;
    if (node.isInvisible || node.isMergedIntoParent || flags.isHidden || isDisabled) {
      return result;
    }
    node.visitChildren((child) {
      result += _evaluateNode(child, renderView, capture);
      return true;
    });
    if (shouldSkipNode(data)) {
      return result;
    }
    final text = data.label.isEmpty ? data.value : data.label;
    for (final element in find.text(text).hitTestable().evaluate()) {
      result += _evaluateElement(node, element, renderView, capture);
    }
    return result;
  }

  Evaluation _evaluateElement(
    SemanticsNode node,
    Element element,
    RenderView renderView,
    _Capture capture,
  ) {
    final renderBox = element.renderObject! as RenderBox;
    final globalTransform = renderBox.getTransformTo(null);
    final paintBounds = MatrixUtils.transformRect(globalTransform, renderBox.paintBounds);
    final rootTransform = Matrix4.identity();
    renderView.applyPaintTransform(renderView.child!, rootTransform);
    rootTransform.multiply(globalTransform);
    final screenBounds = MatrixUtils.transformRect(rootTransform, renderBox.paintBounds);
    var nodeBounds = node.rect;
    for (SemanticsNode? current = node; current != null; current = current.parent) {
      final transform = current.transform;
      if (transform != null) {
        nodeBounds = MatrixUtils.transformRect(transform, nodeBounds);
      }
    }
    final visible = nodeBounds.intersect(screenBounds);
    if (visible.width <= 0 ||
        visible.height <= 0 ||
        isNodeOffScreen(paintBounds, renderView.flutterView)) {
      return const Evaluation.pass();
    }

    final histogram = _colorsWithin(paintBounds, capture);
    if (histogram.isEmpty) {
      return const Evaluation.pass();
    }
    final style = _textStyle(element);
    final target = targetContrastRatio(style.fontSize, bold: style.fontWeight == FontWeight.bold);
    final colors = _dominantColors(histogram);
    final ratio =
        (colors.light.computeLuminance() + 0.05) / (colors.dark.computeLuminance() + 0.05);
    if (ratio >= target - _tolerance) {
      return const Evaluation.pass();
    }
    return Evaluation.fail(
      '$node:\nExpected contrast ratio of at least $target but found '
      '${ratio.toStringAsFixed(2)} for a font size of ${style.fontSize}.\n'
      'light - ${colors.light}, dark - ${colors.dark}\n',
    );
  }

  TextStyle _textStyle(Element element) {
    final widget = element.widget;
    if (widget is EditableText) {
      return widget.style;
    }
    if (widget is! Text) {
      throw StateError('Unexpected widget type: ${widget.runtimeType}');
    }
    final style = widget.style;
    return style == null || style.inherit ? DefaultTextStyle.of(element).style.merge(style) : style;
  }

  Map<int, int> _colorsWithin(Rect bounds, _Capture capture) {
    final scaled = Rect.fromLTRB(
      bounds.left * _scale,
      bounds.top * _scale,
      bounds.right * _scale,
      bounds.bottom * _scale,
    ).intersect(Rect.fromLTWH(0, 0, capture.width.toDouble(), capture.height.toDouble()));
    final counts = <int, int>{};
    for (var y = scaled.top.floor(); y < scaled.bottom.ceil(); y++) {
      for (var x = scaled.left.floor(); x < scaled.right.ceil(); x++) {
        final rgba = capture.pixels.getUint32((y * capture.width + x) * 4);
        counts[rgba] = (counts[rgba] ?? 0) + 1;
      }
    }
    return counts;
  }

  ({Color light, Color dark}) _dominantColors(Map<int, int> histogram) {
    final entries = [
      for (final MapEntry(key: rgba, value: count) in histogram.entries)
        (color: Color(((rgba & 0xFF) << 24) | (rgba >> 8)), count: count),
    ];
    var weighted = 0.0;
    var total = 0;
    for (final entry in entries) {
      weighted += HSLColor.fromColor(entry.color).lightness * entry.count;
      total += entry.count;
    }
    final average = weighted / total;
    Color? light;
    Color? dark;
    var lightCount = 0;
    var darkCount = 0;
    for (final entry in entries) {
      if (HSLColor.fromColor(entry.color).lightness <= average) {
        if (entry.count > darkCount) {
          dark = entry.color;
          darkCount = entry.count;
        }
      } else if (entry.count > lightCount) {
        light = entry.color;
        lightCount = entry.count;
      }
    }
    return (light: light ?? dark!, dark: dark ?? light!);
  }
}
