import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The decorative angular pattern on the sign-in screen.
class Facets extends StatelessWidget {
  const Facets({super.key});

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(painter: _FacetsPainter(), size: Size.infinite);
}

class _FacetsPainter extends CustomPainter {
  const _FacetsPainter();

  static const _size = Size(390, 350);
  static const _facets = <(int, List<Offset>)>[
    (
      0xFF1A222C,
      [Offset(0, 0), Offset(150, 0), Offset(90, 130), Offset(0, 90)],
    ),
    (
      0xFF243040,
      [Offset(150, 0), Offset(290, 0), Offset(230, 110), Offset(90, 130)],
    ),
    (
      0xFF1A222C,
      [Offset(290, 0), Offset(390, 0), Offset(390, 120), Offset(230, 110)],
    ),
    (
      0xFF161D26,
      [Offset(0, 90), Offset(90, 130), Offset(60, 260), Offset(0, 230)],
    ),
    (0xFF3DD6C6, [Offset(90, 130), Offset(230, 110), Offset(190, 240)]),
    (0xFF1C6F70, [Offset(90, 130), Offset(190, 240), Offset(60, 260)]),
    (
      0xFF2C3B4D,
      [Offset(230, 110), Offset(390, 120), Offset(320, 250), Offset(190, 240)],
    ),
    (0xFF1F2935, [Offset(390, 120), Offset(390, 290), Offset(320, 250)]),
    (0xFF1F2935, [Offset(0, 230), Offset(60, 260), Offset(0, 350)]),
    (0xFF243040, [Offset(60, 260), Offset(190, 240), Offset(140, 350)]),
    (0xFF18464C, [Offset(190, 240), Offset(320, 250), Offset(140, 350)]),
    (0xFF161D26, [Offset(320, 250), Offset(390, 290), Offset(300, 350)]),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // Fill the area, cropping what doesn't fit.
    final scale = math.max(
      size.width / _size.width,
      size.height / _size.height,
    );
    canvas
      ..clipRect(Offset.zero & size)
      ..translate(
        (size.width - _size.width * scale) / 2,
        (size.height - _size.height * scale) / 2,
      )
      ..scale(scale);
    for (final (color, points) in _facets) {
      canvas.drawPath(
        Path()..addPolygon(points, true),
        Paint()..color = Color(color),
      );
    }
  }

  @override
  bool shouldRepaint(_FacetsPainter oldDelegate) => false;
}
