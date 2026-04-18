class Session {
  final int? id;
  final DateTime startTime;
  final DateTime? endTime;
  final int durationMinutes;
  final String mode; // '5 MIN', '10 MIN', '25 MIN', '50 MIN'
  final bool completed;

  Session({
    this.id,
    required this.startTime,
    this.endTime,
    required this.durationMinutes,
    required this.mode,
    this.completed = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime?.toIso8601String(),
      'duration_minutes': durationMinutes,
      'mode': mode,
      'completed': completed ? 1 : 0,
    };
  }

  factory Session.fromMap(Map<String, dynamic> map) {
    return Session(
      id: map['id'] as int?,
      startTime: DateTime.parse(map['start_time'] as String),
      endTime: map['end_time'] != null 
          ? DateTime.parse(map['end_time'] as String)
          : null,
      durationMinutes: map['duration_minutes'] as int,
      mode: map['mode'] as String,
      completed: (map['completed'] as int) == 1,
    );
  }
}
