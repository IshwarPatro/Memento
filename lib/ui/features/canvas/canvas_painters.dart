import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/models/memento_models.dart';
import '../../core/theme.dart';

/// Draws a subtle retro 24px pixel dot-grid on the blank parchment canvas.
class PixelDotGridPainter extends CustomPainter {
  const PixelDotGridPainter({this.spacing = 24});

  final double spacing;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = MementoTheme.ink.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;

    for (double x = spacing; x < size.width; x += spacing) {
      for (double y = spacing; y < size.height; y += spacing) {
        canvas.drawRect(Rect.fromLTWH(x, y, 2, 2), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Draws retro corkboard connector threads between pinned cards.
/// Approved links are solid; AI-suggested links are dashed.
class ConnectorThreadPainter extends CustomPainter {
  const ConnectorThreadPainter({
    required this.entriesById,
    required this.connections,
    required this.cardWidth,
  });

  final Map<String, FieldEntry> entriesById;
  final List<EvidenceConnection> connections;
  final double cardWidth;

  Color _colorFor(ConnectionType r) => switch (r) {
        ConnectionType.contradicts => MementoTheme.rose,
        ConnectionType.supports => MementoTheme.navy,
        ConnectionType.sameLocation => MementoTheme.leather,
        ConnectionType.sameEvent => MementoTheme.navy,
        ConnectionType.samePerson => MementoTheme.leather,
        ConnectionType.sameTopic => MementoTheme.greyDark,
      };

  @override
  void paint(Canvas canvas, Size size) {
    for (final conn in connections) {
      final src = entriesById[conn.sourceEntryId];
      final tgt = entriesById[conn.targetEntryId];
      if (src == null || tgt == null) continue;

      final p1 = Offset(src.posX + cardWidth / 2, src.posY + 10);
      final p2 = Offset(tgt.posX + cardWidth / 2, tgt.posY + 10);
      final color = _colorFor(conn.relationship);

      final paint = Paint()
        ..color = color
        ..strokeWidth = conn.status == 'approved' ? 3.0 : 2.5
        ..style = PaintingStyle.stroke;

      if (conn.status == 'approved') {
        canvas.drawLine(p1, p2, paint);
      } else {
        _drawDashedLine(canvas, p1, p2, paint, dash: 8, gap: 6);
      }
    }
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint, {
    required double dash,
    required double gap,
  }) {
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist <= 0) return;
    final ux = dx / dist;
    final uy = dy / dist;
    double traveled = 0;
    while (traveled < dist) {
      final segEnd = math.min(traveled + dash, dist);
      canvas.drawLine(
        Offset(start.dx + ux * traveled, start.dy + uy * traveled),
        Offset(start.dx + ux * segEnd, start.dy + uy * segEnd),
        paint,
      );
      traveled += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant ConnectorThreadPainter oldDelegate) => true;
}
