import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/session.dart';
import '../services/database_service.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final databaseService = context.watch<DatabaseService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistics'),
      ),
      body: FutureBuilder<_StatsSnapshot>(
        future: _loadStats(databaseService),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Unable to load statistics',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            );
          }

          final data = snapshot.data ?? const _StatsSnapshot();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Today',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildStatBox(
                              context,
                              icon: Icons.timer,
                              label: 'Focus Time',
                              value: _formatMinutes(data.todayMinutes),
                              color: Colors.blue,
                            ),
                            _buildStatBox(
                              context,
                              icon: Icons.check_circle,
                              label: 'Sessions',
                              value: '${data.todayCompletedSessions}',
                              color: Colors.green,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.local_fire_department,
                          size: 48,
                          color: Colors.orange,
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${data.streakDays} Day Streak',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            Text(
                              data.streakDays > 0
                                  ? 'Keep the momentum going!'
                                  : 'Complete a session to start your streak.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'This Week',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        _buildWeekBar(context, data.weekStats),
                        const SizedBox(height: 16),
                        Text(
                          '${_formatMinutes(data.weekTotalMinutes)} total',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Recent Sessions',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                _buildRecentSessionsCard(context, data.recentSessions),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<_StatsSnapshot> _loadStats(DatabaseService databaseService) async {
    final todayStats = await databaseService.getTodayStats();
    final streakDays = await databaseService.getCurrentStreak();
    final sessions = await databaseService.getSessions(limit: 120);

    final weekStats = _buildWeekStats(sessions);
    final weekTotalMinutes = weekStats.fold<int>(
      0,
      (sum, day) => sum + day.minutes,
    );

    final recentSessions = sessions
        .where((session) => session.endTime != null)
        .take(8)
        .toList();

    return _StatsSnapshot(
      todayMinutes: todayStats['total_minutes'] as int? ?? 0,
      todayCompletedSessions: todayStats['completed_sessions'] as int? ?? 0,
      streakDays: streakDays,
      weekStats: weekStats,
      weekTotalMinutes: weekTotalMinutes,
      recentSessions: recentSessions,
    );
  }

  List<_DayFocusData> _buildWeekStats(List<Session> sessions) {
    final now = DateTime.now();
    final startDay = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 6));
    final focusMinutesByDate = <String, int>{};

    for (final session in sessions) {
      if (!session.completed) {
        continue;
      }

      final day = DateTime(
        session.startTime.year,
        session.startTime.month,
        session.startTime.day,
      );

      if (day.isBefore(startDay)) {
        continue;
      }

      final key = _dayKey(day);
      focusMinutesByDate.update(
        key,
        (value) => value + session.durationMinutes,
        ifAbsent: () => session.durationMinutes,
      );
    }

    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return List.generate(7, (index) {
      final day = startDay.add(Duration(days: index));
      final key = _dayKey(day);

      return _DayFocusData(
        label: labels[day.weekday - 1],
        minutes: focusMinutesByDate[key] ?? 0,
      );
    });
  }

  Widget _buildStatBox(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 40),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildWeekBar(BuildContext context, List<_DayFocusData> weekStats) {
    final maxMinutes = weekStats.fold<int>(
      0,
      (currentMax, day) => day.minutes > currentMax ? day.minutes : currentMax,
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(weekStats.length, (index) {
        final day = weekStats[index];
        final height = maxMinutes == 0
            ? 4.0
            : math.max(8.0, (day.minutes / maxMinutes) * 80.0);

        return Column(
          children: [
            Container(
              width: 32,
              height: height,
              decoration: BoxDecoration(
                color: day.minutes > 0
                    ? Theme.of(context).colorScheme.primary
                    : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${day.minutes}m',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 8),
            Text(
              day.label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      }),
    );
  }

  Widget _buildRecentSessionsCard(BuildContext context, List<Session> sessions) {
    if (sessions.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: Column(
              children: [
                const Icon(
                  Icons.history,
                  size: 48,
                  color: Colors.grey,
                ),
                const SizedBox(height: 8),
                Text(
                  'No sessions yet',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Flip your cube to start tracking!',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey,
                      ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Card(
      child: Column(
        children: sessions.map((session) {
          return ListTile(
            leading: Icon(
              session.completed ? Icons.check_circle : Icons.timelapse,
              color: session.completed ? Colors.green : Colors.orange,
            ),
            title: Text('${session.mode} • ${session.durationMinutes} min'),
            subtitle: Text(
              _formatSessionWindow(session.startTime, session.endTime),
            ),
            trailing: Text(
              session.completed ? 'Done' : 'Stopped',
              style: Theme.of(context).textTheme.labelMedium,
            ),
          );
        }).toList(),
      ),
    );
  }

  String _formatMinutes(int totalMinutes) {
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    return '${hours}h ${minutes}m';
  }

  String _formatSessionWindow(DateTime start, DateTime? end) {
    String formatTime(DateTime value) {
      final hour = value.hour.toString().padLeft(2, '0');
      final minute = value.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    }

    final startText = formatTime(start);
    final endText = end == null ? '--:--' : formatTime(end);
    return '$startText - $endText';
  }

  String _dayKey(DateTime date) {
    return '${date.year}-${date.month}-${date.day}';
  }
}

class _StatsSnapshot {
  final int todayMinutes;
  final int todayCompletedSessions;
  final int streakDays;
  final List<_DayFocusData> weekStats;
  final int weekTotalMinutes;
  final List<Session> recentSessions;

  const _StatsSnapshot({
    this.todayMinutes = 0,
    this.todayCompletedSessions = 0,
    this.streakDays = 0,
    this.weekStats = const [],
    this.weekTotalMinutes = 0,
    this.recentSessions = const [],
  });
}

class _DayFocusData {
  final String label;
  final int minutes;

  const _DayFocusData({
    required this.label,
    required this.minutes,
  });
}
