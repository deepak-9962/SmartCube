import 'package:flutter/material.dart';
import 'dart:math' as math;

class TimerDisplay extends StatelessWidget {
  final bool isActive;
  final int remainingSeconds;
  final int totalSeconds;
  final String mode;

  const TimerDisplay({
    super.key,
    required this.isActive,
    required this.remainingSeconds,
    required this.totalSeconds,
    required this.mode,
  });

  @override
  Widget build(BuildContext context) {
    final minutes = remainingSeconds ~/ 60;
    final seconds = remainingSeconds % 60;
    final progress = totalSeconds > 0 ? remainingSeconds / totalSeconds : 0.0;

    return Card(
      elevation: 4,
      child: Container(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          children: [
            // Session Mode Label
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: _getModeColor(mode).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                mode,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: _getModeColor(mode),
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Circular Progress
            SizedBox(
              width: 220,
              height: 220,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Background circle
                  CustomPaint(
                    size: const Size(220, 220),
                    painter: _CircleProgressPainter(
                      progress: progress,
                      color: _getModeColor(mode),
                      isActive: isActive,
                    ),
                  ),
                  
                  // Timer text
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}',
                        style: Theme.of(context).textTheme.displayLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 56,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isActive ? 'Focus Time' : 'Ready',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.grey,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Status message
            if (isActive)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.block, color: Colors.red, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Distracting apps blocked',
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              )
            else
              Text(
                'Flip your cube to start a focus session',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey,
                    ),
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }

  Color _getModeColor(String mode) {
    switch (mode) {
      case '5 MIN':
        return Colors.orange;
      case '10 MIN':
        return Colors.amber;
      case '25 MIN':
        return Colors.green;
      case '50 MIN':
        return Colors.blue;
      case 'BREAK':
        return Colors.cyan;
      default:
        return Colors.grey;
    }
  }
}

class _CircleProgressPainter extends CustomPainter {
  final double progress;
  final Color color;
  final bool isActive;

  _CircleProgressPainter({
    required this.progress,
    required this.color,
    required this.isActive,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Background circle
    final backgroundPaint = Paint()
      ..color = color.withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12;
    canvas.drawCircle(center, radius - 6, backgroundPaint);

    // Progress arc
    if (isActive && progress > 0) {
      final progressPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round;

      const startAngle = -math.pi / 2; // Start from top
      final sweepAngle = 2 * math.pi * progress;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - 6),
        startAngle,
        sweepAngle,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_CircleProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.isActive != isActive;
  }
}
