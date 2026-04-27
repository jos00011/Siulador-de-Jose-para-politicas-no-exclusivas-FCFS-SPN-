import 'package:flutter/material.dart';
import '../models/process.dart';

class GanttChartWidget extends StatelessWidget {
  final List<GanttEntry> ganttEntries;
  final int visibleUpTo;

  static const List<Color> _processColors = [
    Color(0xFF6C63FF),
    Color(0xFF00D4AA),
    Color(0xFFFF6B6B),
    Color(0xFFFFD93D),
    Color(0xFF4ECDC4),
    Color(0xFFFF8B94),
    Color(0xFFA8E6CF),
    Color(0xFFFFAA5E),
    Color(0xFF9B59B6),
    Color(0xFF3498DB),
  ];

  const GanttChartWidget({
    super.key,
    required this.ganttEntries,
    this.visibleUpTo = -1,
  });

  List<GanttEntry> get _visible {
    if (visibleUpTo < 0) return ganttEntries;
    return ganttEntries.take(visibleUpTo + 1).toList();
  }

  List<String> get _orderedProcessIds {
    final seen = <String>[];
    for (var e in ganttEntries) {
      if (!seen.contains(e.processId)) seen.add(e.processId);
    }
    return seen;
  }

  Color _colorForId(String id) {
    final ids = _orderedProcessIds;
    return _processColors[ids.indexOf(id) % _processColors.length];
  }

  @override
  Widget build(BuildContext context) {
    if (ganttEntries.isEmpty) return const SizedBox.shrink();

    final visible = _visible;
    final ids = _orderedProcessIds;
    final int totalTime = ganttEntries.last.endTime;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...ids.map((id) => _buildProcessRow(id, visible, totalTime)),
        const SizedBox(height: 4),
        _buildTimeAxis(totalTime),
      ],
    );
  }

  Widget _buildProcessRow(
      String id, List<GanttEntry> visible, int totalTime) {
    final color = _colorForId(id);
    final entries = visible.where((e) => e.processId == id).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 36,
            child: Text(
              id,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double trackWidth = constraints.maxWidth;
                return SizedBox(
                  height: 34,
                  child: Stack(
                    children: [
                      // Empty track background
                      Container(
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                        ),
                      ),
                      // Filled segments for this process
                      ...entries.map((e) {
                        final double left =
                            (e.startTime / totalTime) * trackWidth;
                        final double width =
                            (e.duration / totalTime) * trackWidth;
                        return Positioned(
                          left: left,
                          top: 0,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 400),
                            width: width.clamp(2.0, trackWidth),
                            height: 34,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.75),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: color, width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: color.withValues(alpha: 0.3),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: Stack(
                                children: [
                                  // Hatch lines (diagonal shading like whiteboard)
                                  CustomPaint(
                                    size: Size(
                                        width.clamp(2.0, trackWidth), 34),
                                    painter:
                                        _HatchPainter(color: color),
                                  ),
                                  // Time range label inside block
                                  if (width > 40)
                                    Center(
                                      child: Text(
                                        '${e.startTime}–${e.endTime}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          shadows: [
                                            Shadow(
                                              color: Colors.black54,
                                              blurRadius: 4,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeAxis(int totalTime) {
    final Set<int> ticks = {0};
    for (var e in _visible) {
      ticks.add(e.startTime);
      ticks.add(e.endTime);
    }
    final sorted = ticks.toList()..sort();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(width: 42),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final double trackWidth = constraints.maxWidth;
              return SizedBox(
                height: 26,
                child: Stack(
                  children: [
                    // Horizontal axis line
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 1.5,
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    // Tick labels
                    ...sorted.map((t) {
                      final double left = (t / totalTime) * trackWidth;
                      return Positioned(
                        left: (left - 8).clamp(0.0, trackWidth - 20),
                        top: 6,
                        child: Text(
                          '$t',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.white.withValues(alpha: 0.55),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Diagonal hatch lines — mimics whiteboard shading style
class _HatchPainter extends CustomPainter {
  final Color color;
  const _HatchPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.2)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    const double gap = 8.0;
    for (double x = -size.height; x < size.width + size.height; x += gap) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_HatchPainter old) => old.color != color;
}
