import 'dart:async';
import 'package:flutter/material.dart';
import 'assessment_game2_screen.dart';

// ─── Design tokens (match app theme) ─────────────────────────────────────────
const _kPrimary = Color(0xFF5C35D4);
const _kBg = Color(0xFFF0F2F8);
const _kTextDark = Color(0xFF1A1A2E);
const _kTextMid = Color(0xFF5A5A7A);

// ─── Question model ───────────────────────────────────────────────────────────
class _Q {
  final String label; // shown in header
  final bool isColor; // true → colour_score, false → memory_score

  // Color-tap mode: user taps one of the coloured circles
  final bool isColorTap;
  final List<Color> tapColors;
  final int tapCorrect; // index of correct circle

  // Flash-then-answer mode
  final bool hasFlash;
  final int flashMs;
  final String flashText; // large text shown while flashing
  final List<Color> flashColors; // coloured circles shown while flashing

  // Answer options (MCQ); unused for isColorTap
  final String question;
  final List<String> options;
  final int correct; // correct option index

  const _Q({
    required this.label,
    required this.isColor,
    this.isColorTap = false,
    this.tapColors = const [],
    this.tapCorrect = -1,
    this.hasFlash = false,
    this.flashMs = 2500,
    this.flashText = '',
    this.flashColors = const [],
    required this.question,
    this.options = const [],
    this.correct = -1,
  });
}

// ─── Question data ─────────────────────────────────────────────────────────────
const _qs = <_Q>[
  // ── Colour Q1: tap the yellow circle ─────────────────────────────────────
  _Q(
    label: 'Colour Identification  •  1 of 3',
    isColor: true,
    isColorTap: true,
    tapColors: [
      Color(0xFFE53935), // Red
      Color(0xFF1E88E5), // Blue
      Color(0xFFFFD600), // Yellow  ← correct
      Color(0xFF43A047), // Green
    ],
    tapCorrect: 2,
    question: 'Tap the YELLOW circle',
  ),
  // ── Colour Q2: flash 3 colours → recall first ─────────────────────────────
  _Q(
    label: 'Colour Identification  •  2 of 3',
    isColor: true,
    hasFlash: true,
    flashMs: 2800,
    flashColors: [
      Color(0xFF43A047), // Green  ← first
      Color(0xFFFF8F00), // Orange
      Color(0xFF1E88E5), // Blue
    ],
    question: 'What was the FIRST colour shown?',
    options: ['Red', 'Green', 'Orange', 'Blue'],
    correct: 1, // Green
  ),
  // ── Colour Q3: flash 4 colours → which appeared twice ─────────────────────
  _Q(
    label: 'Colour Identification  •  3 of 3',
    isColor: true,
    hasFlash: true,
    flashMs: 3200,
    flashColors: [
      Color(0xFF1E88E5), // Blue  ← twice
      Color(0xFFE53935), // Red
      Color(0xFF1E88E5), // Blue  ← twice
      Color(0xFFFFD600), // Yellow
    ],
    question: 'Which colour appeared TWICE?',
    options: ['Red', 'Blue', 'Yellow', 'Green'],
    correct: 1, // Blue
  ),
  // ── Memory Q1: flash numbers → recall middle ──────────────────────────────
  _Q(
    label: 'Memory Challenge  •  1 of 3',
    isColor: false,
    hasFlash: true,
    flashMs: 2500,
    flashText: '3   •   7   •   2',
    question: 'What was the MIDDLE number?',
    options: ['3', '7', '2', '9'],
    correct: 1, // 7
  ),
  // ── Memory Q2: flash stars → count ────────────────────────────────────────
  _Q(
    label: 'Memory Challenge  •  2 of 3',
    isColor: false,
    hasFlash: true,
    flashMs: 2000,
    flashText: '★  ★  ★  ★  ★',
    question: 'How many stars were shown?',
    options: ['3', '4', '5', '6'],
    correct: 2, // 5
  ),
  // ── Memory Q3: flash words → which was absent ─────────────────────────────
  _Q(
    label: 'Memory Challenge  •  3 of 3',
    isColor: false,
    hasFlash: true,
    flashMs: 3000,
    flashText: 'CAT   •   DOG   •   SUN',
    question: 'Which word did NOT appear?',
    options: ['CAT', 'DOG', 'SUN', 'HAT'],
    correct: 3, // HAT
  ),
];

// ─── Screen ───────────────────────────────────────────────────────────────────
class AssessmentGame1Screen extends StatefulWidget {
  const AssessmentGame1Screen({super.key});

  @override
  State<AssessmentGame1Screen> createState() => _AssessmentGame1ScreenState();
}

class _AssessmentGame1ScreenState extends State<AssessmentGame1Screen>
    with SingleTickerProviderStateMixin {
  bool _intro = true;
  int _qi = 0;
  bool _flashing = false;
  int? _selected;
  bool _answered = false;
  int _colorScore = 0;
  int _memScore = 0;
  Timer? _timer;
  late AnimationController _flashAnim;

  @override
  void initState() {
    super.initState();
    _flashAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _flashAnim.dispose();
    super.dispose();
  }

  // ─── Navigation ─────────────────────────────────────────────────────────────

  void _startQuestion() {
    final q = _qs[_qi];
    _timer?.cancel();
    setState(() {
      _flashing = q.hasFlash;
      _selected = null;
      _answered = false;
    });
    if (q.hasFlash) {
      _flashAnim.forward(from: 0);
      _timer = Timer(Duration(milliseconds: q.flashMs), () {
        if (mounted) setState(() => _flashing = false);
      });
    }
  }

  void _answer(int i) {
    if (_answered) return;
    final q = _qs[_qi];
    final correct = q.isColorTap ? q.tapCorrect : q.correct;
    final wasCorrect = i == correct;
    setState(() {
      _selected = i;
      _answered = true;
      if (wasCorrect) {
        if (q.isColor) { _colorScore++; } else { _memScore++; }
      }
    });
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 950), _advance);
  }

  void _advance() {
    if (_qi < _qs.length - 1) {
      setState(() => _qi++);
      _startQuestion();
    } else {
      // Game 1 done → navigate to Game 2 with accumulated scores
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => AssessmentGame2Screen(
            colourScore: _colorScore,
            memoryScore: _memScore,
          ),
        ),
      );
    }
  }

  // ─── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(child: _intro ? _buildIntro() : _buildQuestionScreen()),
    );
  }

  // ── Intro ────────────────────────────────────────────────────────────────────

  Widget _buildIntro() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Header card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF3B1FA0), Color(0xFF7C5CE6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF5C35D4).withValues(alpha: 0.35),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.palette_rounded, color: Colors.white, size: 40),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Game 1: Colour & Memory',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Identify colours and remember quick\nflash sequences.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFFCBB8FF),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          _infoTile(
            Icons.color_lens_rounded,
            const Color(0xFF5E35B1),
            'Colour Identification',
            '3 questions — identify and recall colours',
          ),
          const SizedBox(height: 12),
          _infoTile(
            Icons.psychology_rounded,
            const Color(0xFFD63384),
            'Memory Challenge',
            '3 questions — recall flashed sequences',
          ),
          const SizedBox(height: 36),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _kPrimary,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: () {
                setState(() => _intro = false);
                _startQuestion();
              },
              child: const Text(
                'Start Game 1',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoTile(IconData icon, Color color, String title, String sub) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: _kTextDark,
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
                const SizedBox(height: 2),
                Text(sub,
                    style: const TextStyle(color: _kTextMid, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Question screen ───────────────────────────────────────────────────────────

  Widget _buildQuestionScreen() {
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: _flashing ? _buildFlash(_qs[_qi]) : _buildAnswer(_qs[_qi]),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    final progress = (_qi + 1) / _qs.length;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF3B1FA0), Color(0xFF7C5CE6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close_rounded,
                      color: Colors.white70, size: 18),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _qs[_qi].label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              Text(
                '${_qi + 1} / ${_qs.length}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              minHeight: 7,
            ),
          ),
        ],
      ),
    );
  }

  // ── Flash phase ───────────────────────────────────────────────────────────────

  Widget _buildFlash(_Q q) {
    return Column(
      children: [
        const SizedBox(height: 32),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: _kPrimary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            '👀  MEMORIZE!',
            style: TextStyle(
              color: _kPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 14,
              letterSpacing: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 36),
        if (q.flashColors.isNotEmpty)
          Wrap(
            spacing: 14,
            runSpacing: 14,
            alignment: WrapAlignment.center,
            children: q.flashColors
                .map((c) => Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: c,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: c.withValues(alpha: 0.45),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                    ))
                .toList(),
          )
        else
          Text(
            q.flashText,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.bold,
              color: _kTextDark,
              letterSpacing: 3,
            ),
          ),
        const SizedBox(height: 44),
        SizedBox(
          width: 32,
          height: 32,
          child: CircularProgressIndicator(
            color: _kPrimary,
            strokeWidth: 3,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Watch carefully…',
          style: TextStyle(color: _kTextMid, fontSize: 13),
        ),
      ],
    );
  }

  // ── Answer phase ──────────────────────────────────────────────────────────────

  Widget _buildAnswer(_Q q) {
    return Column(
      children: [
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Text(
            q.question,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: _kTextDark,
              height: 1.4,
            ),
          ),
        ),
        const SizedBox(height: 28),
        if (q.isColorTap)
          _buildColorTap(q)
        else
          ...List.generate(
            q.options.length,
            (i) => _optionBtn(i, q.options[i], q.correct),
          ),
      ],
    );
  }

  Widget _buildColorTap(_Q q) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      children: List.generate(q.tapColors.length, (i) {
        final isSelected = _selected == i;
        final correct = q.tapCorrect;
        Color? ringColor;
        if (_answered && isSelected) {
          ringColor = i == correct ? const Color(0xFF43A047) : Colors.red;
        } else if (_answered && i == correct) {
          ringColor = const Color(0xFF43A047);
        }
        return GestureDetector(
          onTap: () => _answer(i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: q.tapColors[i],
              borderRadius: BorderRadius.circular(22),
              border: ringColor != null
                  ? Border.all(color: ringColor, width: 4)
                  : null,
              boxShadow: [
                BoxShadow(
                  color: q.tapColors[i].withValues(alpha: 0.45),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: _answered && i == correct
                ? const Icon(Icons.check_rounded,
                    color: Colors.white, size: 40)
                : null,
          ),
        );
      }),
    );
  }

  Widget _optionBtn(int i, String label, int correct) {
    Color bg = Colors.white;
    Color textColor = _kTextDark;
    IconData? trailingIcon;

    if (_answered && _selected == i) {
      if (i == correct) {
        bg = const Color(0xFF43A047);
        textColor = Colors.white;
        trailingIcon = Icons.check_circle_rounded;
      } else {
        bg = Colors.red;
        textColor = Colors.white;
        trailingIcon = Icons.cancel_rounded;
      }
    } else if (_answered && i == correct) {
      bg = const Color(0xFFE8F5E9);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () => _answer(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _answered
                  ? Colors.transparent
                  : _kPrimary.withValues(alpha: 0.18),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: bg == Colors.white
                      ? _kPrimary.withValues(alpha: 0.1)
                      : Colors.white.withValues(alpha: 0.25),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    String.fromCharCode(65 + i),
                    style: TextStyle(
                      color: bg == Colors.white ? _kPrimary : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ),
              if (trailingIcon != null)
                Icon(trailingIcon, color: Colors.white, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
