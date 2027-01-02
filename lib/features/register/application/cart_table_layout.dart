import 'dart:math' as math;
import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/cart_table_scene.dart';
import 'package:pos/features/register/application/cart_table_placement.dart';

typedef CartTableLine = ({String id, String sku});

final class CartTableLayout extends Equatable {
  const CartTableLayout({required this.table, required this.placements});

  static const int maxItems = 6;
  static const Size minViewport = Size(260, 170);
  static const Size _plainItem = Size(210, 160);
  static const double _headroom = 300;
  static const double _belowSurface = 140;
  static const double _overlap = 0.9;
  static const double _spread = 1.45;
  static const double _rowWidth = 0.78;
  static const Map<int, double> _zoom = <int, double>{1: 1.7, 2: 1.5, 3: 1.25, 4: 1.1, 5: 1.05};

  final Rect table;
  final List<CartTablePlacement> placements;

  static CartTableLayout? arrange({
    required CartTableScene scene,
    required List<CartTableLine> lines,
    required Size viewport,
  }) {
    if (viewport.width < minViewport.width || viewport.height < minViewport.height) {
      return null;
    }
    final tableWidth = scene.tableWidth.toDouble();
    final unit = tableWidth / 1000;
    final neededHeight = _headroom * unit + scene.surfaceBottom + _belowSurface * unit;
    final scale = math.min(viewport.width * 0.97 / tableWidth, viewport.height / neededHeight);
    final spareHeight = math.max<double>(0, viewport.height / scale - neededHeight);
    final tableTop = _headroom * unit + math.min(spareHeight * 0.6, 120 * unit);
    final tableLeft = (viewport.width / scale - tableWidth) / 2;

    final pieces = <_Piece>[
      for (final line in lines.take(maxItems)) _Piece.of(line, scene, _plainItem * unit),
    ];
    final surface = (scene.surfaceBottom - scene.surfaceTop).toDouble();
    final rows = _rows(pieces)
        .map(
          (row) => (
            pieces: row.pieces,
            spacing: row.spacing,
            baseline: tableTop + scene.surfaceTop + surface * row.depth,
          ),
        )
        .toList(growable: false);

    var zoom = _zoom[pieces.length] ?? 1.0;
    for (final row in rows) {
      final rowWidth = row.pieces.fold<double>(0, (sum, p) => sum + p.size.width) * row.spacing;
      zoom = math.min(zoom, tableWidth * _rowWidth / rowWidth);
      for (final piece in row.pieces) {
        zoom = math.min(zoom, (row.baseline - 8 * unit) / piece.size.height);
      }
    }

    final placements = <CartTablePlacement>[];
    for (final row in rows) {
      final advance = zoom * row.spacing;
      final rowWidth = row.pieces.fold<double>(0, (sum, p) => sum + p.size.width) * advance;
      var x = tableLeft + (tableWidth - rowWidth) / 2;
      for (final piece in row.pieces) {
        final size = piece.size * zoom;
        final slot = piece.size.width * advance;
        final center = x + slot / 2;
        placements.add(
          CartTablePlacement(
            lineId: piece.lineId,
            rect: Rect.fromLTWH(
              (center - size.width / 2) * scale,
              (row.baseline - size.height) * scale,
              size.width * scale,
              size.height * scale,
            ),
          ),
        );
        x += slot;
      }
    }
    return CartTableLayout(
      table: Rect.fromLTWH(
        tableLeft * scale,
        tableTop * scale,
        tableWidth * scale,
        scene.tableHeight * scale,
      ),
      placements: List<CartTablePlacement>.unmodifiable(placements),
    );
  }

  static List<({List<_Piece> pieces, double depth, double spacing})> _rows(List<_Piece> pieces) {
    final byHeight = <_Piece>[...pieces]..sort((a, b) => b.standing.compareTo(a.standing));
    if (pieces.length <= 3) {
      return <({List<_Piece> pieces, double depth, double spacing})>[
        if (byHeight.isNotEmpty)
          (pieces: _tallestInMiddle(byHeight), depth: 0.72, spacing: _overlap),
      ];
    }
    final backCount = pieces.length ~/ 2;
    final front = byHeight.skip(backCount).toList()
      ..sort((a, b) => b.size.width.compareTo(a.size.width));
    return <({List<_Piece> pieces, double depth, double spacing})>[
      (pieces: _tallestInMiddle(byHeight.take(backCount).toList()), depth: 0.4, spacing: _overlap),
      (
        pieces: _tallestInMiddle(front),
        depth: 0.94,
        spacing: pieces.length == 4 ? _spread : _overlap,
      ),
    ];
  }

  static List<_Piece> _tallestInMiddle(List<_Piece> sorted) =>
      sorted.length < 3 ? sorted : <_Piece>[sorted[1], sorted[0], sorted[2]];

  @override
  List<Object?> get props => <Object?>[table, placements];
}

final class _Piece {
  const _Piece({required this.lineId, required this.size});

  factory _Piece.of(CartTableLine line, CartTableScene scene, Size plainItem) {
    final item = scene.itemFor(line.sku);
    return _Piece(
      lineId: line.id,
      size: item == null ? plainItem : Size(item.width.toDouble(), item.height.toDouble()),
    );
  }

  final String lineId;
  final Size size;

  double get standing => size.height - size.width / 2;
}
