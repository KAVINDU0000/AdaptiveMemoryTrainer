import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:frontend/motor_coordination/core/constants/app_colors.dart';
import 'package:frontend/motor_coordination/features/gameplay/providers/canvas_provider.dart';

/// A drawing canvas widget where the child draws letters.
class DrawingCanvas extends ConsumerWidget {
  final GlobalKey canvasKey;
  final int canvasId;
  final double width;
  final double height;

  const DrawingCanvas({
    super.key,
    required this.canvasKey,
    required this.canvasId,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canvasSurface =
        ref.watch(canvasNotifierProvider).surfaceFor(canvasId);

    return Container(
      key: canvasKey,
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.canvasWhite,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: Colors.grey.shade300,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.08 * 255).round()),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14.r),
        child: GestureDetector(
          onPanStart: (details) {
            ref
                .read(canvasNotifierProvider.notifier)
                .startStroke(canvasId: canvasId, point: details.localPosition);
          },
          onPanUpdate: (details) {
            ref
                .read(canvasNotifierProvider.notifier)
                .addPoint(canvasId: canvasId, point: details.localPosition);
          },
          onPanEnd: (_) {
            ref.read(canvasNotifierProvider.notifier).endStroke(canvasId);
          },
          child: SizedBox.expand(
            child: CustomPaint(
              painter: _CanvasPainter(
                strokes: canvasSurface.strokes,
                currentStroke: canvasSurface.currentStroke,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Custom painter that renders all strokes on the canvas.
class _CanvasPainter extends CustomPainter {
  final List<DrawingStroke> strokes;
  final DrawingStroke? currentStroke;

  _CanvasPainter({required this.strokes, this.currentStroke});

  @override
  void paint(Canvas canvas, Size size) {
    // Draw completed strokes
    for (final stroke in strokes) {
      _drawStroke(canvas, stroke);
    }

    // Draw current in-progress stroke
    if (currentStroke != null) {
      _drawStroke(canvas, currentStroke!);
    }
  }

  void _drawStroke(Canvas canvas, DrawingStroke stroke) {
    if (stroke.points.length < 2) return;

    final paint = Paint()
      ..color = stroke.color
      ..strokeWidth = stroke.strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final path = Path();
    path.moveTo(stroke.points.first.dx, stroke.points.first.dy);

    for (int i = 1; i < stroke.points.length; i++) {
      path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CanvasPainter oldDelegate) {
    return true; // Always repaint for smooth drawing
  }
}
