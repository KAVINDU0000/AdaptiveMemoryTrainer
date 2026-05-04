import 'dart:async';
import 'package:flutter/material.dart';
import '../services/bpm_manager.dart';
import '../services/heart_rate_service.dart';

class MorphPlaybackScreen extends StatefulWidget {
  final List<List<String>> pairs;
  final int framesPerMorph; // 31 => 000..030
  final int frameDurationMs;
  final int pauseBetweenMorphsMs;

  const MorphPlaybackScreen({
    super.key,
    required this.pairs,
    required this.framesPerMorph,
    required this.frameDurationMs,
    required this.pauseBetweenMorphsMs,
  });

  @override
  State<MorphPlaybackScreen> createState() => _MorphPlaybackScreenState();
}

class _MorphPlaybackScreenState extends State<MorphPlaybackScreen> {
  int pairIndex = 0;
  int frameIndex = 0;
  Timer? timer;
  bool isPausing = false;

  late final List<String> seenSequence;

  @override
  void initState() {
    super.initState();
    seenSequence = _buildSeenSequence(widget.pairs);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _precacheCurrentMorph();
      _startTimer();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  List<String> _buildSeenSequence(List<List<String>> pairs) {
    if (pairs.isEmpty) return [];
    final out = <String>[pairs.first[0]];
    for (final p in pairs) { out.add(p[1]); }
    return out;
  }

  String _pairName(List<String> p) => "${p[0]}_to_${p[1]}";

  String _framePath(int pIdx, int fIdx) {
    final p = widget.pairs[pIdx];
    final name = _pairName(p);
    final frame = fIdx.toString().padLeft(3, '0');
    return "assets/morph_frames/$name/${name}_frame_$frame.png";
  }

  Future<void> _precacheCurrentMorph() async {
    final ctx = context;
    final paths = <String>[];

    for (int i = 0; i < widget.framesPerMorph; i++) {
      paths.add(_framePath(pairIndex, i));
    }
    if (pairIndex + 1 < widget.pairs.length) {
      paths.add(_framePath(pairIndex + 1, 0));
    }

    for (final p in paths) {
      await precacheImage(AssetImage(p), ctx);
    }
  }

  void _startTimer() {
    timer?.cancel();
    timer = Timer.periodic(
      Duration(milliseconds: widget.frameDurationMs),
      (_) => _tick(),
    );
  }

  Future<void> _tick() async {
    if (!mounted || isPausing) return;

    setState(() => frameIndex++);

    if (frameIndex >= widget.framesPerMorph) {
      isPausing = true;
      frameIndex = widget.framesPerMorph - 1;

      await Future.delayed(
        Duration(milliseconds: widget.pauseBetweenMorphsMs),
      );
      if (!mounted) return;

      setState(() {
        pairIndex++;
        frameIndex = 0;
        isPausing = false;
      });

      if (pairIndex >= widget.pairs.length) {
        timer?.cancel();
        Navigator.pop(context, seenSequence);
        return;
      }

      await _precacheCurrentMorph();
    }
  }

  @override
  Widget build(BuildContext context) {
    final safePair = pairIndex.clamp(0, widget.pairs.length - 1);
    final safeFrame = frameIndex.clamp(0, widget.framesPerMorph - 1);

    final framePath = _framePath(safePair, safeFrame);

    final progress =
        (safePair + (safeFrame / widget.framesPerMorph)) /
            widget.pairs.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7), // Soft, low-glare background
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () {
                      timer?.cancel();
                      Navigator.pop(context, null);
                    },
                    icon: const Icon(Icons.close),
                  ),
                  _buildHeartRateInfo(),
                ],
              ),
            ),
            
            // ===== MORPH ANIMATION (CENTER) =====
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: Image.asset(framePath),
                ),
              ),
            ),

            // ===== PLAYBACK PROGRESS (BOTTOM) =====
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.black12,
                    color: const Color(0xFF4CAF50),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Shape ${safePair + 1} of ${widget.pairs.length}",
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2D3142),
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeartRateInfo() {
    final hrService = HeartRateService.instance;
    final bpmManager = BpmManager.instance;

    return StreamBuilder<int>(
      stream: hrService.bpmStream,
      builder: (context, snapshot) {
        if (!hrService.isConnected) {
          return const Text(
            "HR Disconnected",
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13),
          );
        }

        final int bpm = bpmManager.currentBpm;
        final String stress = bpmManager.getStressLevel();

        Color stressColor;
        switch (stress) {
          case "High":
            stressColor = Colors.redAccent;
            break;
          case "Mild":
            stressColor = Colors.orangeAccent;
            break;
          case "Relaxed":
            stressColor = Colors.green;
            break;
          default:
            stressColor = Colors.blueGrey;
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.black12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha((0.05 * 255).round()),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.favorite, color: Colors.redAccent, size: 18),
              const SizedBox(width: 6),
              Text(
                bpm > 0 ? "$bpm bpm" : "-- bpm",
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 12),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: stressColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                stress,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: stressColor),
              ),
            ],
          ),
        );
      },
    );
  }
}
