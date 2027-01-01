import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../services/emissions.dart';
import '../theme.dart';
import '../utils/format.dart';

typedef ScorePoint = ({DateTime date, int score, CiiGrade grade});

/// Günlük skorların zaman içindeki değişimi. Dokunulan veya üzerine gelinen
/// günün değeri başlığın altında yazar; yatay çizgiler sınıf sınırlarıdır.
class ScoreChart extends StatefulWidget {
  /// Tarihe göre sıralı, en az iki gün.
  final List<ScorePoint> points;

  const ScoreChart({super.key, required this.points});

  @override
  State<ScoreChart> createState() => _ScoreChartState();
}

class _ScoreChartState extends State<ScoreChart> {
  int? _selected;

  static const _axisWidth = 26.0;

  double _x(int index, double width) {
    final points = widget.points;
    final first = points.first.date;
    final total = points.last.date.difference(first).inHours;
    final passed = points[index].date.difference(first).inHours;
    return _axisWidth + 6 + passed / total * (width - _axisWidth - 12);
  }

  void _select(Offset position, double width) {
    var nearest = 0;
    for (var i = 1; i < widget.points.length; i++) {
      if ((_x(i, width) - position.dx).abs() <
          (_x(nearest, width) - position.dx).abs()) {
        nearest = i;
      }
    }
    if (nearest != _selected) setState(() => _selected = nearest);
  }

  @override
  void didUpdateWidget(ScoreChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((_selected ?? 0) >= widget.points.length) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    final selected = _selected ?? points.length - 1;
    final point = points[selected];
    final scores = points.map((point) => point.score).toList()..sort();

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('Günlük Skor', 'Daily Score'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr(
              '${formatDate(point.date)}: ${point.score} puan (${point.grade.label})',
              '${formatDate(point.date)}: ${point.score} points (${point.grade.label})',
            ),
            style: const TextStyle(color: mutedText),
          ),
          const SizedBox(height: 12),
          Semantics(
            label: context.tr(
              '${points.length} günün skor grafiği. En düşük ${scores.first}, en yüksek ${scores.last}, son ${points.last.score}.',
              'Score chart for ${points.length} days. Lowest ${scores.first}, highest ${scores.last}, latest ${points.last.score}.',
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                return MouseRegion(
                  onHover: (event) => _select(event.localPosition, width),
                  child: GestureDetector(
                    excludeFromSemantics: true,
                    onTapDown: (details) =>
                        _select(details.localPosition, width),
                    onHorizontalDragUpdate: (details) =>
                        _select(details.localPosition, width),
                    child: CustomPaint(
                      size: Size(width, 170),
                      painter: _ScorePainter(
                        positions: [
                          for (var i = 0; i < points.length; i++) _x(i, width),
                        ],
                        scores: [for (final point in points) point.score],
                        selected: selected,
                        axisWidth: _axisWidth,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final date in [points.first.date, points.last.date])
                Text(
                  formatDate(date),
                  style: const TextStyle(fontSize: 12, color: mutedText),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScorePainter extends CustomPainter {
  final List<double> positions;
  final List<int> scores;
  final int selected;
  final double axisWidth;

  const _ScorePainter({
    required this.positions,
    required this.scores,
    required this.selected,
    required this.axisWidth,
  });

  static const _line = Color(0xFF0277BD);

  @override
  void paint(Canvas canvas, Size size) {
    double y(num score) => 6 + (1 - score / 100) * (size.height - 12);

    final grid = Paint()..color = const Color(0xFFE2E8F0);
    for (final grade in CiiGrade.values) {
      final bottom = y(grade.minScore);
      final top = y(grade == CiiGrade.a ? 100 : grade.maxScore + 1);
      canvas.drawLine(
        Offset(axisWidth, bottom),
        Offset(size.width, bottom),
        grid..strokeWidth = grade == CiiGrade.c ? 2 : 1,
      );
      final label = TextPainter(
        text: TextSpan(
          text: grade.label,
          style: const TextStyle(
            color: mutedText,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(4, (top + bottom - label.height) / 2));
    }

    final offsets = [
      for (var i = 0; i < scores.length; i++)
        Offset(positions[i], y(scores[i])),
    ];
    canvas.drawLine(
      Offset(offsets[selected].dx, 0),
      Offset(offsets[selected].dx, size.height),
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..strokeWidth = 1,
    );
    canvas.drawPath(
      Path()..addPolygon(offsets, false),
      Paint()
        ..color = _line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
    // Uzun dönemde noktalar üst üste biner; yalnızca seçili olan çizilir.
    for (var i = 0; i < offsets.length; i++) {
      if (i != selected && offsets.length > 31) continue;
      canvas.drawCircle(offsets[i], 6, Paint()..color = Colors.white);
      canvas.drawCircle(
        offsets[i],
        i == selected ? 5 : 4,
        Paint()..color = i == selected ? navy : _line,
      );
    }
  }

  @override
  bool shouldRepaint(_ScorePainter old) =>
      old.selected != selected ||
      old.positions.length != positions.length ||
      old.positions.last != positions.last ||
      old.scores != scores;
}
