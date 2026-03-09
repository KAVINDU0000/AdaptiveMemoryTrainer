import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'canvas_provider.g.dart';

/// Represents a single stroke on the canvas
class DrawingStroke {
  final List<Offset> points;
  final Color color;
  final double strokeWidth;

  const DrawingStroke({
    required this.points,
    this.color = const Color(0xFF1A1A1A),
    this.strokeWidth = 18.0,
  });
}

/// State for the drawing canvas
class DrawingSurfaceState {
  final List<DrawingStroke> strokes;
  final DrawingStroke? currentStroke;

  const DrawingSurfaceState({
    this.strokes = const [],
    this.currentStroke,
  });

  bool get isEmpty => strokes.isEmpty && currentStroke == null;

  DrawingSurfaceState copyWith({
    List<DrawingStroke>? strokes,
    DrawingStroke? currentStroke,
    bool clearCurrentStroke = false,
  }) {
    return DrawingSurfaceState(
      strokes: strokes ?? this.strokes,
      currentStroke:
          clearCurrentStroke ? null : (currentStroke ?? this.currentStroke),
    );
  }
}

class CanvasState {
  final Map<int, DrawingSurfaceState> surfaces;

  const CanvasState({
    this.surfaces = const {},
  });

  DrawingSurfaceState surfaceFor(int canvasId) =>
      surfaces[canvasId] ?? const DrawingSurfaceState();

  bool isCanvasEmpty(int canvasId) => surfaceFor(canvasId).isEmpty;
}

@riverpod
class CanvasNotifier extends _$CanvasNotifier {
  @override
  CanvasState build() {
    return const CanvasState();
  }

  /// Start a new stroke when the user puts their finger down
  void startStroke({
    required int canvasId,
    required Offset point,
  }) {
    _updateSurface(
      canvasId,
      state.surfaceFor(canvasId).copyWith(
            currentStroke: DrawingStroke(points: [point]),
          ),
    );
  }

  /// Add a point to the current stroke as the finger moves
  void addPoint({
    required int canvasId,
    required Offset point,
  }) {
    final surface = state.surfaceFor(canvasId);
    if (surface.currentStroke == null) return;
    final updatedPoints = [...surface.currentStroke!.points, point];
    _updateSurface(
      canvasId,
      surface.copyWith(
        currentStroke: DrawingStroke(points: updatedPoints),
      ),
    );
  }

  /// End the current stroke when the finger lifts
  void endStroke(int canvasId) {
    final surface = state.surfaceFor(canvasId);
    if (surface.currentStroke == null) return;
    _updateSurface(
      canvasId,
      DrawingSurfaceState(
        strokes: [...surface.strokes, surface.currentStroke!],
      ),
    );
  }

  /// Clear strokes for one canvas or reset all canvases.
  void clear([int? canvasId]) {
    if (canvasId == null) {
      state = const CanvasState();
      return;
    }

    final updatedSurfaces = Map<int, DrawingSurfaceState>.from(state.surfaces)
      ..remove(canvasId);
    state = CanvasState(surfaces: updatedSurfaces);
  }

  /// Export the canvas drawing as a 224x224 PNG image
  /// (matching the ML model's expected input size)
  Future<Uint8List> exportToImage({
    required int canvasId,
    required Size canvasSize,
  }) async {
    const int exportSize = 224;
    final surface = state.surfaceFor(canvasId);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, exportSize.toDouble(), exportSize.toDouble()),
    );

    // White background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, exportSize.toDouble(), exportSize.toDouble()),
      Paint()..color = Colors.white,
    );

    // Scale factor from canvas widget size to 224x224
    final scaleX = exportSize / canvasSize.width;
    final scaleY = exportSize / canvasSize.height;

    // Draw all strokes
    final allStrokes = [...surface.strokes];
    for (final stroke in allStrokes) {
      if (stroke.points.length < 2) continue;

      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = stroke.strokeWidth * scaleX
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      final path = Path();
      path.moveTo(
        stroke.points.first.dx * scaleX,
        stroke.points.first.dy * scaleY,
      );

      for (int i = 1; i < stroke.points.length; i++) {
        path.lineTo(
          stroke.points[i].dx * scaleX,
          stroke.points[i].dy * scaleY,
        );
      }

      canvas.drawPath(path, paint);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(exportSize, exportSize);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

    if (byteData == null) {
      throw Exception('Failed to export canvas to image');
    }

    return byteData.buffer.asUint8List();
  }

  void _updateSurface(int canvasId, DrawingSurfaceState surface) {
    state = CanvasState(
      surfaces: {
        ...state.surfaces,
        canvasId: surface,
      },
    );
  }
}
