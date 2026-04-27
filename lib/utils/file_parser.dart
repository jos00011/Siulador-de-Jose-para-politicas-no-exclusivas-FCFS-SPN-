import '../models/process.dart';

class FileParser {
  /// Parse process list from CSV or TXT content.
  /// 
  /// Expected formats:
  /// CSV: id,arrival_time,burst_time  (with or without header)
  /// TXT: id arrival_time burst_time  (space/tab separated)
  static List<Process> parse(String content, String filename) {
    final List<Process> processes = [];
    final List<String> lines = content
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    bool isCsv = filename.toLowerCase().endsWith('.csv');

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];

      // Skip header lines
      if (_isHeaderLine(line)) continue;

      // Skip comment lines
      if (line.startsWith('#') || line.startsWith('//')) continue;

      List<String> parts;
      if (isCsv) {
        parts = line.split(',').map((p) => p.trim()).toList();
      } else {
        parts = line.split(RegExp(r'\s+')).map((p) => p.trim()).toList();
      }

      if (parts.length < 3) {
        throw FormatException(
            'Línea ${i + 1}: Se esperan 3 campos (id, llegada, ráfaga), se encontraron ${parts.length}');
      }

      final String id = parts[0];
      final int? arrival = int.tryParse(parts[1]);
      final int? burst = int.tryParse(parts[2]);

      if (arrival == null) {
        throw FormatException(
            'Línea ${i + 1}: Tiempo de llegada inválido: "${parts[1]}"');
      }
      if (burst == null || burst <= 0) {
        throw FormatException(
            'Línea ${i + 1}: Tiempo de ráfaga inválido: "${parts[2]}" (debe ser > 0)');
      }
      if (arrival < 0) {
        throw FormatException(
            'Línea ${i + 1}: Tiempo de llegada negativo no permitido');
      }

      // Check for duplicate IDs
      if (processes.any((p) => p.id == id)) {
        throw FormatException('ID duplicado encontrado: "$id"');
      }

      processes.add(Process(id: id, arrivalTime: arrival, burstTime: burst));
    }

    if (processes.isEmpty) {
      throw FormatException('El archivo no contiene procesos válidos');
    }

    return processes;
  }

  static bool _isHeaderLine(String line) {
    final lower = line.toLowerCase();
    return lower.contains('proceso') ||
        lower.contains('process') ||
        lower.contains('id') && lower.contains('llegada') ||
        lower.contains('id') && lower.contains('arrival') ||
        lower.contains('pid') && lower.contains('burst');
  }

  /// Generate a sample CSV file content for reference
  static String sampleCsv() {
    return '''# Formato: id,tiempo_llegada,tiempo_rafaga
P1,0,5
P2,1,3
P3,2,8
P4,3,2
P5,4,4
''';
  }

  /// Generate a sample TXT file content for reference
  static String sampleTxt() {
    return '''# Formato: id tiempo_llegada tiempo_rafaga
P1 0 5
P2 1 3
P3 2 8
P4 3 2
P5 4 4
''';
  }
}
