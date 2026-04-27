import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../models/process.dart';
import '../algorithms/scheduler.dart';
import '../utils/file_parser.dart';
import '../widgets/gantt_chart_widget.dart';
import '../widgets/results_table.dart';
import '../widgets/process_input_form.dart';

enum Policy { fcfs, spn }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  Policy _selectedPolicy = Policy.fcfs;
  List<Process> _processes = [];
  SchedulingResult? _result;
  String? _errorMessage;
  bool _isRunning = false;
  bool _isAnimating = false;

  // Step-by-step animation
  int _currentStep = -1; // -1 = show all, >=0 step index
  bool _stepMode = false;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    _pulseAnimation =
        Tween<double>(begin: 0.8, end: 1.0).animate(_pulseController);

    // Default sample processes
    _processes = [
      Process(id: 'P1', arrivalTime: 0, burstTime: 5),
      Process(id: 'P2', arrivalTime: 1, burstTime: 3),
      Process(id: 'P3', arrivalTime: 2, burstTime: 8),
      Process(id: 'P4', arrivalTime: 3, burstTime: 2),
    ];
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'txt'],
        withData: true,
      );

      if (result == null) return;

      final file = result.files.first;
      String content;

      if (file.bytes != null) {
        content = String.fromCharCodes(file.bytes!);
      } else if (file.path != null) {
        content = await File(file.path!).readAsString();
      } else {
        throw Exception('No se pudo leer el archivo');
      }

      final processes = FileParser.parse(content, file.name);
      setState(() {
        _processes = processes;
        _errorMessage = null;
        _result = null;
      });

      _showSnack('✅ Cargados ${processes.length} procesos desde ${file.name}',
          isError: false);
    } catch (e) {
      _showSnack('❌ Error al leer archivo: $e', isError: true);
    }
  }

  void _runScheduler() {
    if (_processes.isEmpty) {
      setState(() => _errorMessage = 'Agrega al menos un proceso antes de ejecutar.');
      return;
    }

    // Check for duplicate IDs
    final ids = _processes.map((p) => p.id).toList();
    if (ids.toSet().length != ids.length) {
      setState(() => _errorMessage = 'Hay IDs de proceso duplicados.');
      return;
    }

    setState(() {
      _isRunning = true;
      _errorMessage = null;
      _result = null;
      _stepMode = false;
      _currentStep = -1;
    });

    // Simulate slight delay for visual feedback
    Future.delayed(const Duration(milliseconds: 300), () {
      try {
        SchedulingResult result;
        if (_selectedPolicy == Policy.fcfs) {
          result = FCFSScheduler.schedule(_processes);
        } else {
          result = SPNScheduler.schedule(_processes);
        }

        setState(() {
          _result = result;
          _isRunning = false;
        });
      } catch (e) {
        setState(() {
          _errorMessage = 'Error en la simulación: $e';
          _isRunning = false;
        });
      }
    });
  }

  Future<void> _runStepByStep() async {
    if (_processes.isEmpty) return;

    SchedulingResult result;
    if (_selectedPolicy == Policy.fcfs) {
      result = FCFSScheduler.schedule(_processes);
    } else {
      result = SPNScheduler.schedule(_processes);
    }

    setState(() {
      _result = result;
      _stepMode = true;
      _currentStep = 0;
      _isAnimating = true;
    });

    for (int i = 0; i < result.ganttChart.length; i++) {
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      setState(() => _currentStep = i);
    }

    setState(() => _isAnimating = false);
  }

  void _showSnack(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade900 : const Color(0xFF00D4AA).withOpacity(0.9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildPolicySelector(),
                const SizedBox(height: 20),
                _buildInputSection(),
                const SizedBox(height: 20),
                if (_errorMessage != null) _buildError(),
                if (_isRunning) _buildLoading(),
                if (_result != null) ...[
                  _buildGanttSection(),
                  const SizedBox(height: 20),
                  _buildResultsSection(),
                ],
                const SizedBox(height: 40),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 120,
      pinned: true,
      backgroundColor: const Color(0xFF0F0F1A),
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6C63FF), Color(0xFF00D4AA)],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.memory_rounded, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 10),
            const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Simulador de Jose',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'FCFS & SPN — No Expulsivos',
                  style: TextStyle(fontSize: 10, color: Color(0xFF6C63FF)),
                ),
              ],
            ),
          ],
        ),
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1A1A2E), Color(0xFF0F0F1A)],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPolicySelector() {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(
            icon: Icons.tune_rounded,
            title: 'Política de Planificación',
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _PolicyButton(
                  label: 'FCFS',
                  subtitle: 'First Come First Served',
                  icon: Icons.queue_rounded,
                  selected: _selectedPolicy == Policy.fcfs,
                  color: const Color(0xFF6C63FF),
                  onTap: () => setState(() {
                    _selectedPolicy = Policy.fcfs;
                    _result = null;
                  }),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PolicyButton(
                  label: 'SPN',
                  subtitle: 'Shortest Process Next',
                  icon: Icons.speed_rounded,
                  selected: _selectedPolicy == Policy.spn,
                  color: const Color(0xFF00D4AA),
                  onTap: () => setState(() {
                    _selectedPolicy = Policy.spn;
                    _result = null;
                  }),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInputSection() {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _SectionTitle(
                  icon: Icons.table_rows_rounded,
                  title: 'Procesos',
                ),
              ),
              // File upload button
              TextButton.icon(
                icon: const Icon(Icons.upload_file_rounded, size: 16),
                label: const Text('Cargar CSV/TXT'),
                onPressed: _pickFile,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF6C63FF),
                  textStyle: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Ingresa los datos manualmente o carga un archivo CSV/TXT',
            style: TextStyle(
              color: Colors.white.withOpacity(0.35),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 16),
          ProcessInputForm(
            processes: _processes,
            onProcessesChanged: (p) => setState(() {
              _processes = p;
              _result = null;
            }),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  icon: _isRunning
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.play_arrow_rounded),
                  label: Text(_isRunning ? 'Simulando...' : 'Simular'),
                  onPressed: _isRunning || _isAnimating ? null : _runScheduler,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _selectedPolicy == Policy.fcfs
                        ? const Color(0xFF6C63FF)
                        : const Color(0xFF00D4AA),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.skip_next_rounded, size: 18),
                  label: const Text('Paso a paso'),
                  onPressed:
                      _isRunning || _isAnimating ? null : _runStepByStep,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white70,
                    side:
                        BorderSide(color: Colors.white.withOpacity(0.2)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.redAccent, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: ScaleTransition(
        scale: _pulseAnimation,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF6C63FF).withOpacity(0.1),
                const Color(0xFF00D4AA).withOpacity(0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: const Color(0xFF6C63FF).withOpacity(0.3)),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.psychology_rounded,
                  color: Color(0xFF6C63FF), size: 20),
              SizedBox(width: 12),
              Text(
                'Ejecutando algoritmo...',
                style: TextStyle(color: Color(0xFF6C63FF), fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGanttSection() {
    final result = _result!;
    final visibleUpTo = _stepMode ? _currentStep : result.ganttChart.length - 1;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _SectionTitle(
                  icon: Icons.bar_chart_rounded,
                  title: 'Diagrama de Gantt',
                  badge: _selectedPolicy == Policy.fcfs ? 'FCFS' : 'SPN',
                ),
              ),
              if (_stepMode && _isAnimating)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00D4AA).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 10,
                        height: 10,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.5,
                          color: Color(0xFF00D4AA),
                        ),
                      ),
                      SizedBox(width: 6),
                      Text('Animando',
                          style: TextStyle(
                              fontSize: 11, color: Color(0xFF00D4AA))),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          GanttChartWidget(
            ganttEntries: result.ganttChart,
            visibleUpTo: visibleUpTo,
          ),
          if (_stepMode) ...[
            const SizedBox(height: 12),
            _buildStepControls(result),
          ],
        ],
      ),
    );
  }

  Widget _buildStepControls(SchedulingResult result) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.skip_previous_rounded),
          onPressed: _currentStep > 0
              ? () => setState(() => _currentStep--)
              : null,
          color: Colors.white54,
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              thumbColor: const Color(0xFF6C63FF),
              activeTrackColor: const Color(0xFF6C63FF),
              inactiveTrackColor: Colors.white.withOpacity(0.1),
            ),
            child: Slider(
              value: _currentStep.toDouble(),
              min: 0,
              max: (result.ganttChart.length - 1).toDouble(),
              divisions: result.ganttChart.length - 1,
              onChanged: (v) =>
                  setState(() => _currentStep = v.round()),
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.skip_next_rounded),
          onPressed: _currentStep < result.ganttChart.length - 1
              ? () => setState(() => _currentStep++)
              : null,
          color: Colors.white54,
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            '${_currentStep + 1} / ${result.ganttChart.length}',
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildResultsSection() {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(
            icon: Icons.analytics_rounded,
            title: 'Resultados',
          ),
          const SizedBox(height: 16),
          ResultsTable(
            processes: _result!.processes,
            avgWaitingTime: _result!.avgWaitingTime,
            avgTurnaroundTime: _result!.avgTurnaroundTime,
          ),
        ],
      ),
    );
  }
}

// ─── Reusable widgets ────────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: child,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? badge;

  const _SectionTitle({
    required this.icon,
    required this.title,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF6C63FF), size: 18),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (badge != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6C63FF), Color(0xFF00D4AA)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              badge!,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _PolicyButton extends StatelessWidget {
  final String label;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _PolicyButton({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.15) : Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color : Colors.white.withOpacity(0.1),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? color : Colors.white38, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: selected ? color : Colors.white70,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: selected
                          ? color.withOpacity(0.7)
                          : Colors.white.withOpacity(0.3),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, color: color, size: 16),
          ],
        ),
      ),
    );
  }
}
