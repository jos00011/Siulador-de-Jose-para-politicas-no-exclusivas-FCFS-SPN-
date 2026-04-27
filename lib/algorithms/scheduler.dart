import '../models/process.dart';

class FCFSScheduler {
  static SchedulingResult schedule(List<Process> inputProcesses) {
    // Deep copy and sort by arrival time
    List<Process> processes = inputProcesses
        .map((p) => p.copyWith())
        .toList()
      ..sort((a, b) => a.arrivalTime.compareTo(b.arrivalTime));

    List<GanttEntry> gantt = [];
    int currentTime = 0;

    for (var process in processes) {
      // CPU idles if process hasn't arrived yet
      if (currentTime < process.arrivalTime) {
        currentTime = process.arrivalTime;
      }

      int start = currentTime;
      currentTime += process.burstTime;

      process.completionTime = currentTime;
      process.turnaroundTime = process.completionTime - process.arrivalTime;
      process.waitingTime = process.turnaroundTime - process.burstTime;

      gantt.add(GanttEntry(
        processId: process.id,
        startTime: start,
        endTime: currentTime,
      ));
    }

    double avgWT = processes.map((p) => p.waitingTime).reduce((a, b) => a + b) /
        processes.length;
    double avgTAT =
        processes.map((p) => p.turnaroundTime).reduce((a, b) => a + b) /
            processes.length;

    return SchedulingResult(
      processes: processes,
      ganttChart: gantt,
      avgWaitingTime: avgWT,
      avgTurnaroundTime: avgTAT,
    );
  }
}

class SPNScheduler {
  /// Shortest Process Next (non-preemptive)
  static SchedulingResult schedule(List<Process> inputProcesses) {
    List<Process> processes = inputProcesses.map((p) => p.copyWith()).toList();
    List<GanttEntry> gantt = [];
    List<Process> completed = [];

    int currentTime = 0;
    List<Process> remaining = List.from(processes);

    while (remaining.isNotEmpty) {
      // Get processes that have arrived
      List<Process> available = remaining
          .where((p) => p.arrivalTime <= currentTime)
          .toList();

      if (available.isEmpty) {
        // CPU idle: jump to next arrival
        int nextArrival =
            remaining.map((p) => p.arrivalTime).reduce((a, b) => a < b ? a : b);
        currentTime = nextArrival;
        continue;
      }

      // Pick shortest burst time (SPN)
      available.sort((a, b) {
        int cmp = a.burstTime.compareTo(b.burstTime);
        if (cmp != 0) return cmp;
        return a.arrivalTime.compareTo(b.arrivalTime); // tie-break: FCFS
      });

      Process selected = available.first;
      remaining.remove(selected);

      int start = currentTime;
      currentTime += selected.burstTime;

      selected.completionTime = currentTime;
      selected.turnaroundTime = selected.completionTime - selected.arrivalTime;
      selected.waitingTime = selected.turnaroundTime - selected.burstTime;

      gantt.add(GanttEntry(
        processId: selected.id,
        startTime: start,
        endTime: currentTime,
      ));

      completed.add(selected);
    }

    double avgWT =
        completed.map((p) => p.waitingTime).reduce((a, b) => a + b) /
            completed.length;
    double avgTAT =
        completed.map((p) => p.turnaroundTime).reduce((a, b) => a + b) /
            completed.length;

    return SchedulingResult(
      processes: completed,
      ganttChart: gantt,
      avgWaitingTime: avgWT,
      avgTurnaroundTime: avgTAT,
    );
  }
}
