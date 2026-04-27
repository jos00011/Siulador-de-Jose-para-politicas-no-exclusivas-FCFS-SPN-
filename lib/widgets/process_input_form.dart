import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/process.dart';

class ProcessInputForm extends StatefulWidget {
  final List<Process> processes;
  final Function(List<Process>) onProcessesChanged;

  const ProcessInputForm({
    super.key,
    required this.processes,
    required this.onProcessesChanged,
  });

  @override
  State<ProcessInputForm> createState() => _ProcessInputFormState();
}

class _ProcessInputFormState extends State<ProcessInputForm> {
  late List<_ProcessRow> _rows;

  @override
  void initState() {
    super.initState();
    _rows = widget.processes.isNotEmpty
        ? widget.processes
            .map((p) => _ProcessRow(
                  idController: TextEditingController(text: p.id),
                  arrivalController:
                      TextEditingController(text: '${p.arrivalTime}'),
                  burstController:
                      TextEditingController(text: '${p.burstTime}'),
                ))
            .toList()
        : [_emptyRow(1)];
  }

  _ProcessRow _emptyRow(int n) => _ProcessRow(
        idController: TextEditingController(text: 'P$n'),
        arrivalController: TextEditingController(text: '0'),
        burstController: TextEditingController(text: ''),
      );

  void _addRow() {
    setState(() => _rows.add(_emptyRow(_rows.length + 1)));
  }

  void _removeRow(int index) {
    if (_rows.length <= 1) return;
    setState(() {
      _rows[index].dispose();
      _rows.removeAt(index);
    });
    _notifyChanges();
  }

  void _notifyChanges() {
    final processes = <Process>[];
    for (var row in _rows) {
      final id = row.idController.text.trim();
      final arrival = int.tryParse(row.arrivalController.text.trim());
      final burst = int.tryParse(row.burstController.text.trim());
      if (id.isNotEmpty && arrival != null && burst != null && burst > 0) {
        processes.add(Process(id: id, arrivalTime: arrival, burstTime: burst));
      }
    }
    widget.onProcessesChanged(processes);
  }

  @override
  void dispose() {
    for (var row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            children: [
              const Expanded(flex: 2, child: _ColHeader('ID')),
              const SizedBox(width: 8),
              const Expanded(flex: 3, child: _ColHeader('Llegada')),
              const SizedBox(width: 8),
              const Expanded(flex: 3, child: _ColHeader('Ráfaga')),
              const SizedBox(width: 32),
            ],
          ),
        ),
        ...List.generate(_rows.length, (i) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: _buildField(_rows[i].idController,
                      hint: 'P${i + 1}', onChanged: (_) => _notifyChanges()),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: _buildNumberField(_rows[i].arrivalController,
                      hint: '0', onChanged: (_) => _notifyChanges()),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: _buildNumberField(_rows[i].burstController,
                      hint: '1', onChanged: (_) => _notifyChanges()),
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: Icon(Icons.remove_circle_outline,
                      color: _rows.length > 1
                          ? Colors.redAccent.withOpacity(0.7)
                          : Colors.white.withOpacity(0.2),
                      size: 20),
                  onPressed: _rows.length > 1 ? () => _removeRow(i) : null,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Agregar proceso'),
            onPressed: _addRow,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF6C63FF),
              side: BorderSide(color: const Color(0xFF6C63FF).withOpacity(0.4)),
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildField(TextEditingController ctrl,
      {required String hint, required Function(String) onChanged}) {
    return TextField(
      controller: ctrl,
      onChanged: onChanged,
      style: const TextStyle(color: Colors.white, fontSize: 13),
      decoration: _inputDecoration(hint),
    );
  }

  Widget _buildNumberField(TextEditingController ctrl,
      {required String hint, required Function(String) onChanged}) {
    return TextField(
      controller: ctrl,
      onChanged: onChanged,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: const TextStyle(color: Colors.white, fontSize: 13),
      decoration: _inputDecoration(hint),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.white.withOpacity(0.25), fontSize: 13),
      filled: true,
      fillColor: Colors.white.withOpacity(0.05),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide:
            const BorderSide(color: Color(0xFF6C63FF), width: 1.5),
      ),
    );
  }
}

class _ProcessRow {
  final TextEditingController idController;
  final TextEditingController arrivalController;
  final TextEditingController burstController;

  _ProcessRow({
    required this.idController,
    required this.arrivalController,
    required this.burstController,
  });

  void dispose() {
    idController.dispose();
    arrivalController.dispose();
    burstController.dispose();
  }
}

class _ColHeader extends StatelessWidget {
  final String text;
  const _ColHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: Colors.white.withOpacity(0.45),
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }
}
