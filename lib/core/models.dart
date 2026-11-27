class PlanExercise {
  const PlanExercise({
    required this.id,
    required this.exerciseId,
    required this.name,
    required this.sets,
    required this.repMin,
    required this.repMax,
    required this.rest,
  });
  final int id, exerciseId, sets, repMin, repMax, rest;
  final String name;
}

class PlanDay {
  const PlanDay(
      {required this.id,
      required this.name,
      required this.weekday,
      required this.exercises});
  final int id;
  final String name;
  final int weekday; // 1=Monday ... 7=Sunday (DateTime.weekday)
  final List<PlanExercise> exercises;
}

class Plan {
  const Plan({required this.id, required this.name, required this.days});
  final int id;
  final String name;
  final List<PlanDay> days;

  PlanDay? dayFor(int weekday) {
    for (final d in days) {
      if (d.weekday == weekday) return d;
    }
    return null;
  }
}

class SessionSummary {
  const SessionSummary({
    required this.id,
    required this.planName,
    required this.dayName,
    required this.startedAt,
    required this.duration,
    required this.volumeKg,
    required this.completedSets,
  });
  final int id, completedSets;
  final String planName, dayName;
  final DateTime startedAt;
  final Duration duration;
  final double volumeKg;
}
