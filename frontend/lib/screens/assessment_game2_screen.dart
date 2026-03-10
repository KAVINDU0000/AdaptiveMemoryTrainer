import 'dart:async';
import 'package:flutter/material.dart';
import '../services/assessment_service.dart';
import 'main_platform_home.dart';

// ─── Design tokens ────────────────────────────────────────────────────────────
const _kPrimary = Color(0xFF5C35D4);
const _kBg = Color(0xFFF0F2F8);
const _kTextDark = Color(0xFF1A1A2E);
const _kTextMid = Color(0xFF5A5A7A);

// ─── Question model ───────────────────────────────────────────────────────────
enum _QType { mcq, tapSequence }

class _Q {
  final String label;
  final bool isReading; // true → reading_score, false → motor_score
  final _QType type;
  final String question;
  // MCQ
  final List<String> options;
  final int correct;
  // Tap-sequence (motor Q1)
  // Circles at 4 fixed positions show labels; user taps ascending order 1→2→3→4
  // positions: topLeft=0, topRight=1, bottomLeft=2, bottomRight=3
  // circleLabels: what number each position shows
  final List<int> circleLabels; // index = position, value = displayed number
  // Correct tap order by position index
  final List<int> correctTapOrder;

  const _Q({
    required this.label,
    required this.isReading,
    this.type = _QType.mcq,
    required this.question,
    this.options = const [],
    this.correct = -1,
    this.circleLabels = const [],
    this.correctTapOrder = const [],
  });
}

// ─── Question data ─────────────────────────────────────────────────────────────
const _qs = <_Q>[
  // ── Reading Q1: spelling ──────────────────────────────────────────────────
  _Q(
    label: 'Reading Skills  •  1 of 3',
    isReading: true,
    question: 'Which word is spelled CORRECTLY?',
    options: ['kat', 'cat', 'cet', 'catt'],
    correct: 1, // cat
  ),
  // ── Reading Q2: missing letter ────────────────────────────────────────────
  _Q(
    label: 'Reading Skills  •  2 of 3',
    isReading: true,
    question: 'What letter completes the word?\n\nD _ G',
    options: ['A', 'O', 'U', 'E'],
    correct: 1, // DOG
  ),
  // ── Reading Q3: word meaning ──────────────────────────────────────────────
  _Q(
    label: 'Reading Skills  •  3 of 3',
    isReading: true,
    question: 'The boy ran FAST to school.\n\nFAST means…',
    options: ['Slowly', 'Quickly', 'Loudly', 'Carefully'],
    correct: 1, // Quickly
  ),
  // ── Motor Q1: tap sequence ────────────────────────────────────────────────
  // Circles at [topLeft=3, topRight=1, bottomLeft=4, bottomRight=2]
  // Correct tap order by position: [1, 3, 0, 2] (tap 1 first → topRight, then 2 → bottomRight, then 3 → topLeft, then 4 → bottomLeft)
  _Q(
    label: 'Motor Coordination  •  1 of 3',
    isReading: false,
    type: _QType.tapSequence,
    question: 'Tap the circles in order:\n1 → 2 → 3 → 4',
    circleLabels: [3, 1, 4, 2], // position: topLeft=3, topRight=1, bottomLeft=4, bottomRight=2
    correctTapOrder: [1, 3, 0, 2],
  ),
  // ── Motor Q2: direction ────────────────────────────────────────────────────
  _Q(
    label: 'Motor Coordination  •  2 of 3',
    isReading: false,
    question: '→\n\nWhich direction does this arrow point?',
    options: ['Up  ↑', 'Left  ←', 'Right  →', 'Down  ↓'],
    correct: 2, // Right
  ),
  // ── Motor Q3: spatial reasoning ────────────────────────────────────────────
  _Q(
    label: 'Motor Coordination  •  3 of 3',
    isReading: false,
    question: 'Positions in a row:\n\nA — B — C — D\n\nYou are at A. Move 2 steps right. Where are you?',
    options: ['A', 'B', 'C', 'D'],
    correct: 2, // C
  ),
];

// ─── Screen ───────────────────────────────────────────────────────────────────
class AssessmentGame2Screen extends StatefulWidget {
  final int colourScore;
  final int memoryScore;

  const AssessmentGame2Screen({
    super.key,
    required this.colourScore,
    required this.memoryScore,
  });

  @override
  State<AssessmentGame2Screen> createState() => _AssessmentGame2ScreenState();
}

class _AssessmentGame2ScreenState extends State<AssessmentGame2Screen> {
  bool _intro = true;
  int _qi = 0;
  int? _selected;
  bool _answered = false;
  int _readScore = 0;
  int _motorScore = 0;
  bool _saving = false;

  // Motor tap-sequence state
  List<int> _tappedPositions = [];
  bool _tapDone = false;
  bool _tapCorrect = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ─── Logic ──────────────────────────────────────────────────────────────────

  void _startQuestion() {
    _timer?.cancel();
    setState(() {
      _selected = null;
      _answered = false;
      _tappedPositions = [];
      _tapDone = false;
      _tapCorrect = false;
    });
  }

  void _answer(int i) {
    if (_answered) return;
    final q = _qs[_qi];
    final wasCorrect = i == q.correct;
    setState(() {
      _selected = i;
      _answered = true;
      if (wasCorrect) {
        if (q.isReading) {
          _readScore++;
        } else {
          _motorScore++;
        }
      }
    });
    _timer = Timer(const Duration(milliseconds: 950), _advance);
  }

  void _tapSequencePosition(int posIndex) {
    if (_tapDone) return;
    final q = _qs[_qi];
    if (_tappedPositions.contains(posIndex)) return;

    final newTapped = [..._tappedPositions, posIndex];

    // Check if the tap so far is in correct order
    final expectedSoFar = q.correctTapOrder.take(newTapped.length).toList();
    final isCorrectSoFar = _listEquals(newTapped, expectedSoFar);

    if (!isCorrectSoFar) {
      // Wrong tap → show error, reset after delay
      setState(() {
        _tappedPositions = newTapped;
        _tapDone = true;
        _tapCorrect = false;
      });
      _timer = Timer(const Duration(milliseconds: 1200), () {
        setState(() {
          _tappedPositions = [];
          _tapDone = false;
        });
      });
      return;
    }

    setState(() => _tappedPositions = newTapped);

    if (newTapped.length == q.correctTapOrder.length) {
      // All tapped in correct order
      setState(() {
        _tapDone = true;
        _tapCorrect = true;
        _motorScore++;
        _answered = true;
      });
      _timer = Timer(const Duration(milliseconds: 950), _advance);
    }
  }

  bool _listEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Future<void> _advance() async {
    if (_qi < _qs.length - 1) {
      setState(() => _qi++);
      _startQuestion();
    } else {
      await _finish();
    }
  }

  Future<void> _finish() async {
    setState(() => _saving = true);
    await AssessmentService.complete(
      colour: widget.colourScore,
      memory: widget.memoryScore,
      reading: _readScore,
      motor: _motorScore,
    );
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainPlatformHome()),
        (route) => false,
      );
    }
  }

  // ─── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_saving) {
      return const Scaffold(
        backgroundColor: _kBg,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: _kPrimary),
              SizedBox(height: 20),
              Text(
                'Analysing your results…',
                style: TextStyle(
                  color: _kTextMid,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(child: _intro ? _buildIntro() : _buildQuestionScreen()),
    );
  }

  // ── Intro ─────────────────────────────────────────────────────────────────────

  Widget _buildIntro() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF00695C), Color(0xFF26A69A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00897B).withValues(alpha: 0.35),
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
                  child: const Icon(Icons.menu_book_rounded,
                      color: Colors.white, size: 40),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Game 2: Reading & Motor',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Test your reading ability and\nmotor coordination.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFFB2DFDB),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          _infoTile(
            Icons.menu_book_rounded,
            const Color(0xFF00897B),
            'Reading Skills',
            '3 questions — spelling, vocabulary & meaning',
          ),
          const SizedBox(height: 12),
          _infoTile(
            Icons.touch_app_rounded,
            const Color(0xFFE65100),
            'Motor Coordination',
            '3 questions — sequencing & spatial reasoning',
          ),
          const SizedBox(height: 36),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00897B),
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: () {
                setState(() => _intro = false);
                _startQuestion();
              },
              child: const Text(
                'Start Game 2',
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
    final q = _qs[_qi];
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: q.type == _QType.tapSequence
                ? _buildTapSequence(q)
                : _buildMCQ(q),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    final progress = (_qi + 1) / _qs.length;
    final isReading = _qs[_qi].isReading;
    final colors = isReading
        ? [const Color(0xFF00695C), const Color(0xFF26A69A)]
        : [const Color(0xFFBF360C), const Color(0xFFF4511E)];

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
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

  // ── MCQ ───────────────────────────────────────────────────────────────────────

  Widget _buildMCQ(_Q q) {
    return Column(
      children: [
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(22),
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
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _kTextDark,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 28),
        ...List.generate(
          q.options.length,
          (i) => _optionBtn(i, q.options[i], q.correct, q.isReading),
        ),
      ],
    );
  }

  Widget _optionBtn(int i, String label, int correct, bool isReading) {
    final accent = isReading ? const Color(0xFF00897B) : const Color(0xFFE65100);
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
                  : accent.withValues(alpha: 0.2),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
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
                      ? accent.withValues(alpha: 0.12)
                      : Colors.white.withValues(alpha: 0.25),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    String.fromCharCode(65 + i),
                    style: TextStyle(
                      color: bg == Colors.white ? accent : Colors.white,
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

  // ── Tap sequence ──────────────────────────────────────────────────────────────

  Widget _buildTapSequence(_Q q) {
    // positions: 0=topLeft, 1=topRight, 2=bottomLeft, 3=bottomRight
    return Column(
      children: [
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(22),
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
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _kTextDark,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 32),
        if (_tapDone && _tapCorrect)
          _tapResultBanner(true)
        else if (_tapDone && !_tapCorrect)
          _tapResultBanner(false),
        const SizedBox(height: 16),
        // 2x2 grid of circles
        SizedBox(
          height: 220,
          child: GridView.count(
            crossAxisCount: 2,
            mainAxisSpacing: 20,
            crossAxisSpacing: 20,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: List.generate(4, (pos) {
              final label = q.circleLabels[pos];
              final tapIndex = _tappedPositions.indexOf(pos);
              final isTapped = tapIndex >= 0;

              Color circleBg = const Color(0xFFEEE9FF);
              Color circleFg = _kPrimary;
              if (isTapped) {
                if (_tapDone && !_tapCorrect) {
                  circleBg = Colors.red.shade100;
                  circleFg = Colors.red;
                } else {
                  circleBg = _kPrimary;
                  circleFg = Colors.white;
                }
              }

              return GestureDetector(
                onTap: () => _tapSequencePosition(pos),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: circleBg,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _kPrimary.withValues(alpha: isTapped ? 0.3 : 0.1),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      '$label',
                      style: TextStyle(
                        color: circleFg,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 16),
        // Tap progress indicator
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(4, (i) {
            final done = i < _tappedPositions.length;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: done ? 24 : 16,
              height: 8,
              decoration: BoxDecoration(
                color: done ? _kPrimary : _kPrimary.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _tapResultBanner(bool success) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: success
            ? const Color(0xFF43A047).withValues(alpha: 0.12)
            : Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            success ? Icons.check_circle_rounded : Icons.refresh_rounded,
            color: success ? const Color(0xFF43A047) : Colors.red,
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            success ? 'Correct order!' : 'Wrong — try again',
            style: TextStyle(
              color: success ? const Color(0xFF43A047) : Colors.red,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
