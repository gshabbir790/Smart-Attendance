import 'dart:math' as math;

import 'package:flutter/material.dart';

/// اسٹیک بار چارٹ (حاضری کے لیے: حاضر / غیر حاضر / رخصت)
class StackedBarChart extends StatelessWidget {
  final List<String> labels;
  final List<List<double>> series;
  final List<Color> colors;
  final double height;
  const StackedBarChart({
    super.key,
    required this.labels,
    required this.series,
    required this.colors,
    this.height = 190,
  });

  @override
  Widget build(BuildContext context) {
    final tc = Theme.of(context).brightness == Brightness.dark ? Colors.white60 : const Color(0xFF64708A);
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _StackedPainter(labels, series, colors, tc)),
    );
  }
}

class _StackedPainter extends CustomPainter {
  final List<String> labels;
  final List<List<double>> series;
  final List<Color> colors;
  final Color textColor;
  _StackedPainter(this.labels, this.series, this.colors, this.textColor);

  void _text(Canvas c, String s, Offset o, {double size = 10, Color? color, bool right = false}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(fontSize: size, color: color ?? textColor)),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = right ? o.dx - tp.width : o.dx - tp.width / 2;
    tp.paint(c, Offset(dx, o.dy));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final n = labels.length;
    if (n == 0) return;
    const left = 30.0, bottom = 20.0, topPad = 8.0;
    var maxV = 0.0;
    for (var i = 0; i < n; i++) {
      var t = 0.0;
      for (final s in series) {
        t += s[i];
      }
      maxV = math.max(maxV, t);
    }
    if (maxV <= 0) maxV = 4;
    var step = (maxV / 4).ceil();
    if (step > 10) step = ((step + 4) ~/ 5) * 5;
    if (step < 1) step = 1;
    final axisMax = (step * 4).toDouble();
    final w = size.width - left;
    final h = size.height - bottom - topPad;

    final grid = Paint()
      ..color = textColor.withOpacity(0.18)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = topPad + h - h * i / 4;
      canvas.drawLine(Offset(left, y), Offset(size.width, y), grid);
      _text(canvas, '${step * i}', Offset(left - 5, y - 6), right: true, size: 9);
    }

    final slot = w / n;
    final barW = math.min(26.0, slot * 0.64);
    final every = n <= 16 ? 1 : (n / 12).ceil();
    for (var i = 0; i < n; i++) {
      final cx = left + slot * (i + 0.5);
      var y = topPad + h;
      for (var k = 0; k < series.length; k++) {
        final v = series[k][i];
        if (v <= 0) continue;
        final bh = v / axisMax * h;
        final rect = Rect.fromLTWH(cx - barW / 2, y - bh, barW, bh);
        canvas.drawRRect(
          RRect.fromRectAndCorners(rect, topLeft: const Radius.circular(4), topRight: const Radius.circular(4)),
          Paint()..color = colors[k],
        );
        y -= bh;
      }
      if (i % every == 0) {
        _text(canvas, labels[i], Offset(cx, size.height - bottom + 5), size: 9.5);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ڈونٹ (دائرہ) چارٹ
class DonutChart extends StatelessWidget {
  final List<double> values;
  final List<Color> colors;
  final String centerText;
  final String? subText;
  final double size;
  const DonutChart({
    super.key,
    required this.values,
    required this.colors,
    required this.centerText,
    this.subText,
    this.size = 130,
  });

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).brightness == Brightness.dark ? Colors.white60 : const Color(0xFF64708A);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(alignment: Alignment.center, children: [
        CustomPaint(
          size: Size(size, size),
          painter: _DonutPainter(values, colors, muted.withOpacity(0.18)),
        ),
        Column(mainAxisSize: MainAxisSize.min, children: [
          Text(centerText, style: TextStyle(fontSize: size * 0.2, fontWeight: FontWeight.w800)),
          if (subText != null) Text(subText!, style: TextStyle(fontSize: size * 0.09, color: muted)),
        ]),
      ]),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  final Color track;
  _DonutPainter(this.values, this.colors, this.track);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.14;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    final total = values.fold(0.0, (a, b) => a + b);
    if (total <= 0) return;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      if (values[i] <= 0) continue;
      final sweep = values[i] / total * math.pi * 2;
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt
        ..color = colors[i];
      canvas.drawArc(rect, start, math.max(0.0, sweep - 0.02), false, p);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class LegendDot extends StatelessWidget {
  final Color color;
  final String text;
  const LegendDot(this.color, this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
      const SizedBox(width: 5),
      Text(text, style: const TextStyle(fontSize: 12)),
    ]);
  }
}
