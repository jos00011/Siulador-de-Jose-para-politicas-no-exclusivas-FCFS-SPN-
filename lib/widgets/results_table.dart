import 'package:flutter/material.dart';
import '../models/process.dart';

class ResultsTable extends StatelessWidget {
  final List<Process> processes;
  final double avgWaitingTime;
  final double avgTurnaroundTime;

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

  const ResultsTable({
    super.key,
    required this.processes,
    required this.avgWaitingTime,
    required this.avgTurnaroundTime,
  });

  Color _colorForIndex(int i) => _processColors[i % _processColors.length];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildTable(),
        const SizedBox(height: 16),
        _buildAverages(),
      ],
    );
  }

  Widget _buildTable() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          children: [
            _buildHeader(),
            ...List.generate(processes.length, (i) {
              return _buildRow(processes[i], i);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: Colors.white.withOpacity(0.06),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: const [
          Expanded(flex: 2, child: _HeaderCell('Proceso')),
          Expanded(flex: 2, child: _HeaderCell('Llegada')),
          Expanded(flex: 2, child: _HeaderCell('Ráfaga')),
          Expanded(flex: 2, child: _HeaderCell('Fin')),
          Expanded(flex: 2, child: _HeaderCell('T. Espera')),
          Expanded(flex: 3, child: _HeaderCell('T. Retorno')),
        ],
      ),
    );
  }

  Widget _buildRow(Process p, int index) {
    final color = _colorForIndex(index);
    final isEven = index % 2 == 0;
    return Container(
      color: isEven ? Colors.transparent : Colors.white.withOpacity(0.02),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: color.withOpacity(0.6), blurRadius: 4)
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  p.id,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Expanded(flex: 2, child: _DataCell('${p.arrivalTime}')),
          Expanded(flex: 2, child: _DataCell('${p.burstTime}')),
          Expanded(flex: 2, child: _DataCell('${p.completionTime}')),
          Expanded(
            flex: 2,
            child: _DataCell(
              '${p.waitingTime}',
              highlight: p.waitingTime > 0,
              highlightColor: const Color(0xFFFFD93D),
            ),
          ),
          Expanded(
            flex: 3,
            child: _DataCell(
              '${p.turnaroundTime}',
              highlight: true,
              highlightColor: const Color(0xFF00D4AA),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAverages() {
    return Row(
      children: [
        Expanded(
          child: _MetricCard(
            label: 'Promedio T. Espera',
            value: avgWaitingTime.toStringAsFixed(2),
            color: const Color(0xFFFFD93D),
            icon: Icons.hourglass_empty_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _MetricCard(
            label: 'Promedio T. Retorno',
            value: avgTurnaroundTime.toStringAsFixed(2),
            color: const Color(0xFF00D4AA),
            icon: Icons.timer_outlined,
          ),
        ),
      ],
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final String text;
  const _HeaderCell(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: Colors.white.withOpacity(0.5),
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _DataCell extends StatelessWidget {
  final String text;
  final bool highlight;
  final Color highlightColor;

  const _DataCell(
    this.text, {
    this.highlight = false,
    this.highlightColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: highlight ? highlightColor : Colors.white.withOpacity(0.8),
        fontSize: 13,
        fontWeight: highlight ? FontWeight.w600 : FontWeight.w400,
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 11,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
