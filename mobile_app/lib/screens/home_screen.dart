import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/ble_service.dart';
import '../services/database_service.dart';
import '../widgets/timer_display.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Auto-connect to cube on app start
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BleService>().startScanning();
    });
  }

  @override
  Widget build(BuildContext context) {
    final bleService = context.watch<BleService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Focus Cube'),
        actions: [
          // Connection status indicator
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                Icon(
                  bleService.isConnected
                      ? Icons.bluetooth_connected
                      : Icons.bluetooth_disabled,
                  color: bleService.isConnected ? Colors.green : Colors.grey,
                ),
                const SizedBox(width: 8),
                if (!bleService.isConnected && bleService.isScanning)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Connection Card
              if (!bleService.isConnected) _buildConnectionCard(context, bleService),
              
              const SizedBox(height: 20),
              
              // Timer Display Card
              TimerDisplay(
                isActive: bleService.sessionActive,
                remainingSeconds: bleService.timerRemaining,
                totalSeconds: bleService.sessionDuration * 60,
                mode: bleService.currentMode,
              ),
              
              const SizedBox(height: 24),
              
              // Today's Stats Card
              _buildStatsCard(context),
              
              const SizedBox(height: 24),
              
              // Quick Actions
              _buildQuickActions(context, bleService),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConnectionCard(BuildContext context, BleService bleService) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Icon(
              Icons.bluetooth_searching,
              size: 48,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              bleService.isScanning
                  ? 'Searching for Focus Cube...'
                  : 'Not Connected',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Make sure your cube is powered on',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (!bleService.isScanning)
              FilledButton.icon(
                onPressed: () => bleService.startScanning(),
                icon: const Icon(Icons.refresh),
                label: const Text('Scan Again'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCard(BuildContext context) {
    final databaseService = context.watch<DatabaseService>();

    return FutureBuilder<_HomeStatsData>(
      future: _loadHomeStats(databaseService),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(24.0),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Text(
                'Unable to load stats right now',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          );
        }

        final stats = snapshot.data ?? const _HomeStatsData();

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Today\'s Progress',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatItem(
                      context,
                      icon: Icons.timer,
                      label: 'Focus Time',
                      value: _formatMinutes(stats.totalMinutes),
                      color: Colors.blue,
                    ),
                    _buildStatItem(
                      context,
                      icon: Icons.check_circle,
                      label: 'Sessions',
                      value: '${stats.completedSessions}',
                      color: Colors.green,
                    ),
                    _buildStatItem(
                      context,
                      icon: Icons.local_fire_department,
                      label: 'Streak',
                      value: '${stats.streakDays} days',
                      color: Colors.orange,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<_HomeStatsData> _loadHomeStats(DatabaseService databaseService) async {
    final today = await databaseService.getTodayStats();
    final streak = await databaseService.getCurrentStreak();

    return _HomeStatsData(
      totalMinutes: today['total_minutes'] as int? ?? 0,
      completedSessions: today['completed_sessions'] as int? ?? 0,
      streakDays: streak,
    );
  }

  String _formatMinutes(int totalMinutes) {
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    return '${hours}h ${minutes}m';
  }

  Widget _buildStatItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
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

  Widget _buildQuickActions(BuildContext context, BleService bleService) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: const Icon(Icons.play_arrow),
              label: const Text('Start 25 min'),
              onPressed: () async {
                final messenger = ScaffoldMessenger.maybeOf(context);

                if (!bleService.isConnected) {
                  messenger?.showSnackBar(
                    const SnackBar(content: Text('Connect to Focus Cube first')),
                  );
                  return;
                }

                final success = await bleService.startSessionFromApp(25);
                if (!mounted) return;

                messenger?.showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? '25 min session command sent'
                          : 'Remote start is unavailable. Flip cube to Face 1.',
                    ),
                  ),
                );
              },
            ),
            ActionChip(
              avatar: const Icon(Icons.coffee),
              label: const Text('Take Break'),
              onPressed: () async {
                final messenger = ScaffoldMessenger.maybeOf(context);

                if (!bleService.isConnected) {
                  messenger?.showSnackBar(
                    const SnackBar(content: Text('Connect to Focus Cube first')),
                  );
                  return;
                }

                final success = await bleService.startBreakFromApp();
                if (!mounted) return;

                messenger?.showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Break mode command sent'
                          : 'Remote break is unavailable. Flip cube to Break face.',
                    ),
                  ),
                );
              },
            ),
            ActionChip(
              avatar: const Icon(Icons.stop),
              label: const Text('Stop Session'),
              onPressed: bleService.sessionActive
                  ? () async {
                      final messenger = ScaffoldMessenger.maybeOf(context);
                      final success = await bleService.stopSession();
                      if (!mounted) return;

                      messenger?.showSnackBar(
                        SnackBar(
                          content: Text(
                            success
                                ? 'Stop command sent to cube'
                                : 'Session stopped locally',
                          ),
                        ),
                      );
                    }
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}

class _HomeStatsData {
  final int totalMinutes;
  final int completedSessions;
  final int streakDays;

  const _HomeStatsData({
    this.totalMinutes = 0,
    this.completedSessions = 0,
    this.streakDays = 0,
  });
}
