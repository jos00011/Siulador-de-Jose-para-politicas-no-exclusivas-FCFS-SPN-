class Process {
  final String id;
  final int arrivalTime;
  final int burstTime;
  int waitingTime;
  int turnaroundTime;
  int completionTime;
  int remainingTime;

  Process({
    required this.id,
    required this.arrivalTime,
    required this.burstTime,
    this.waitingTime = 0,
    this.turnaroundTime = 0,
    this.completionTime = 0,
  }) : remainingTime = burstTime;

  Process copyWith({
    String? id,
    int? arrivalTime,
    int? burstTime,
    int? waitingTime,
    int? turnaroundTime,
    int? completionTime,
    int? remainingTime,
  }) {
    return Process(
      id: id ?? this.id,
      arrivalTime: arrivalTime ?? this.arrivalTime,
      burstTime: burstTime ?? this.burstTime,
      waitingTime: waitingTime ?? this.waitingTime,
      turnaroundTime: turnaroundTime ?? this.turnaroundTime,
      completionTime: completionTime ?? this.completionTime,
    )..remainingTime = remainingTime ?? this.remainingTime;
  }

  @override
  String toString() =>
      'Process($id, arrival: $arrivalTime, burst: $burstTime)';
}

class GanttEntry {
  final String processId;
  final int startTime;
  final int endTime;

  GanttEntry({
    required this.processId,
    required this.startTime,
    required this.endTime,
  });

  int get duration => endTime - startTime;
}

class SchedulingResult {
  final List<Process> processes;
  final List<GanttEntry> ganttChart;
  final double avgWaitingTime;
  final double avgTurnaroundTime;

  SchedulingResult({
    required this.processes,
    required this.ganttChart,
    required this.avgWaitingTime,
    required this.avgTurnaroundTime,
  });
}
