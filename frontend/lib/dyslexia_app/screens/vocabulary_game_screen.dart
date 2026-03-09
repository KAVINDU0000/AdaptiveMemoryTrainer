import 'package:flutter/material.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../services/language_notifier.dart';
import '../widgets/feedback_dialog.dart';

class VocabularyGameScreen extends StatefulWidget {
  final int level;
  const VocabularyGameScreen({super.key, required this.level});

  @override
  State<VocabularyGameScreen> createState() => _VocabularyGameScreenState();
}

class _VocabularyGameScreenState extends State<VocabularyGameScreen>
    with TickerProviderStateMixin {
  final ApiService _apiService = ApiService();

  // Unique session ID so the backend avoids repeating questions in this play-through
  late String _sessionId;

  bool _isLoading = false;
  Map<String, dynamic>? _currentQuestion;
  String? _selectedAnswer;
  int _correctCount = 0;
  int _totalAttempts = 0;

  static const int _totalQuestions = 5;

  static const Map<int, int> _requiredCorrect = {
    1: 3, 2: 3, 3: 3, 4: 3, 5: 3,
    6: 3, 7: 3, 8: 3, 9: 4, 10: 4,
  };

  late AnimationController _pulseController;
  late AnimationController _cardController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _cardAnimation;

  // Option colours — same palette as fluency word-chips
  static const List<List<Color>> _optionGradients = [
    [Color(0xFFE8D5FF), Color(0xFFD4BAFF)],
    [Color(0xFFB8F5D8), Color(0xFF93EAC0)],
    [Color(0xFFFFD4C2), Color(0xFFFFB89A)],
    [Color(0xFFB8E8FF), Color(0xFF90D4F7)],
  ];
  static const List<Color> _optionAccents = [
    Color(0xFF9B59B6),
    Color(0xFF27AE60),
    Color(0xFFE67E22),
    Color(0xFF2980B9),
  ];
  static const List<Color> _optionLightAccents = [
    Color(0xFFE8D5FF),
    Color(0xFFB8F5D8),
    Color(0xFFFFD4C2),
    Color(0xFFB8E8FF),
  ];

  @override
  void initState() {
    super.initState();
    // Unique ID for this play-through — used by backend to avoid repeating questions
    _sessionId = 'vocab_${widget.level}_${DateTime.now().microsecondsSinceEpoch}';

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnimation =
        Tween<double>(begin: 0.92, end: 1.08).animate(_pulseController);

    _cardController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _cardAnimation = CurvedAnimation(
      parent: _cardController,
      curve: Curves.easeOutBack,
    );
    _loadQuestion();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _cardController.dispose();
    _apiService.clearVocabularySession(_sessionId);
    super.dispose();
  }

  Future<void> _loadQuestion() async {
    setState(() {
      _isLoading = true;
      _selectedAnswer = null;
    });
    _cardController.reset();
    try {
      final question = await _apiService.getVocabularyQuestion(
        level: widget.level,
        sessionId: _sessionId,
        language: LanguageNotifier.instance.value,
      );
      setState(() => _currentQuestion = question);
      _cardController.forward();
    } catch (e) {
      _showErrorDialog('Failed to load question: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _checkAnswer() async {
    if (_selectedAnswer == null || _currentQuestion == null) return;
    setState(() => _isLoading = true);
    try {
      final result = await _apiService.checkVocabularyAnswer(
        questionId: _currentQuestion!['question_id'],
        answer: _selectedAnswer!,
      );
      final isCorrect = result['is_correct'] ?? false;
      final correctAnswer = result['correct_answer'] ?? '';
      final explanation = result['explanation'] ?? '';

      setState(() {
        _totalAttempts++;
        if (isCorrect) _correctCount++;
      });

      if (mounted) {
        final allDone = _totalAttempts >= _totalQuestions;
        FeedbackDialog.show(
          context,
          isCorrect: isCorrect,
          message: isCorrect
              ? 'Excellent! You got it right!'
              : 'Not quite. The correct answer is: $correctAnswer',
          details: explanation,
          onContinue: () {
            if (allDone) {
              _showLevelCompleteDialog();
            } else {
              _loadQuestion();
            }
          },
        );
      }
    } catch (e) {
      _showErrorDialog('Failed to check answer: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  int _calcStars() {
    if (_correctCount >= _totalQuestions) return 3;
    if (_correctCount >= _totalQuestions - 1) return 2;
    return 1;
  }

  Future<void> _showLevelCompleteDialog() async {
    final required = _requiredCorrect[widget.level] ?? 3;
    final passed = _correctCount >= required;
    final stars = passed ? _calcStars() : 0;
    if (passed) {
      final score = (_correctCount / _totalQuestions) * 100;
      final prefs = await SharedPreferences.getInstance();
      final playerName = prefs.getString('player_name') ?? 'Player';
      _apiService.saveScore(
        playerName: playerName,
        gameType: 'vocabulary',
        level: widget.level,
        score: score,
      );
    }
    if (!mounted) return;
    // Capture the navigator from the game screen's context BEFORE the dialog
    // is pushed. Inside the dialog builder the `context` parameter shadows the
    // outer one, so the second Navigator.pop would use a deactivated context
    // and silently fail to return the result to the level map.
    final navigator = Navigator.of(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        title: Text(
          passed ? '🎉 Level ${widget.level} Complete!' : '😅 Keep Trying!',
          style: const TextStyle(fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (passed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (i) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Text(
                      '★',
                      style: TextStyle(
                        fontSize: 28,
                        color: i < stars
                            ? const Color(0xFFFACC15)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                  )),
                ),
              ),
            Text(
              passed
                  ? 'You answered $_correctCount / $_totalQuestions correctly!'
                  : 'You got $_correctCount / $_totalQuestions. Need $required to pass.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 12),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: passed
                    ? const Color(0xFFDCFCE7)
                    : const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '$_correctCount / $_totalQuestions correct',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: passed
                      ? const Color(0xFF166534)
                      : const Color(0xFF991B1B),
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (!passed)
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                // Reset session so retry gets fresh questions
                _apiService.clearVocabularySession(_sessionId);
                _sessionId = 'vocab_${widget.level}_${DateTime.now().microsecondsSinceEpoch}';
                setState(() {
                  _correctCount = 0;
                  _totalAttempts = 0;
                  _selectedAnswer = null;
                });
                _loadQuestion();
              },
              child: const Text('Try Again'),
            ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext); // dismiss the dialog
              navigator.pop(stars);         // return stars (0 = fail) to level map
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: passed
                  ? const Color(0xFFF97316)
                  : const Color(0xFF6B7280),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: Text(passed ? '🏆 Awesome!' : 'Back'),
          ),
        ],
      ),
    );
  }

  void _showInstructions() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.info_outline_rounded,
                color: Color(0xFFF97316), size: 22),
            SizedBox(width: 10),
            Text('How to Play'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _InstructionStep(num: '1', text: 'Read the question carefully'),
            _InstructionStep(num: '2', text: 'Tap the answer you think is correct'),
            _InstructionStep(num: '3', text: 'Press Submit Answer to confirm'),
            _InstructionStep(num: '4', text: 'Answer all 5 questions to finish the level'),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF97316),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Got it!'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Oops!'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFF8F0), // warm white
              Color(0xFFFFEDD5), // light orange tint
              Color(0xFFFED7AA), // soft orange
              Color(0xFFFDBA74), // peach
            ],
            stops: [0.0, 0.3, 0.65, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: _isLoading
                    ? _buildLoader()
                    : _currentQuestion == null
                        ? _buildErrorView()
                        : _buildQuestionView(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header ───────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        border: Border(
          bottom: BorderSide(
            color: Colors.grey.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Back button — circular, like fluency
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                    color: const Color(0xFFF97316).withValues(alpha: 0.35),
                    width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(Icons.arrow_back_ios_new,
                  color: Color(0xFFF97316), size: 16),
            ),
          ),
          const SizedBox(width: 14),
          // Title
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '🧠 Vocabulary Builder',
                  style: TextStyle(
                    color: Color(0xFF431407),
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Expand your word power!',
                  style: TextStyle(
                    color: Color(0xFFF97316),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          // Level badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF97316),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Level ${widget.level}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Info button
          GestureDetector(
            onTap: _showInstructions,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                    color: const Color(0xFFF97316), width: 1.5),
              ),
              child: const Icon(Icons.info_outline_rounded,
                  color: Color(0xFFF97316), size: 20),
            ),
          ),
        ],
      ),
    );
  }

  // ── Loader ───────────────────────────────────────────────────────────────────
  Widget _buildLoader() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ScaleTransition(
            scale: _pulseAnimation,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF97316).withValues(alpha: 0.25),
                    blurRadius: 24,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: const Center(
                child: Text('🧠', style: TextStyle(fontSize: 48)),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Shimmer.fromColors(
            baseColor: const Color(0xFFF97316),
            highlightColor: const Color(0xFFFFEDD5),
            child: const Text(
              '✨ Fetching your question...',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFFF97316),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Error view ───────────────────────────────────────────────────────────────
  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.wifi_off_rounded, size: 72, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text('Could not load question',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _loadQuestion,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF97316),
              foregroundColor: Colors.white,
              padding:
                  const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
            ),
          ),
        ],
      ),
    );
  }

  // ── Question view ────────────────────────────────────────────────────────────
  Widget _buildQuestionView() {
    final question = _currentQuestion!['question'] as String? ?? '';
    final options = _currentQuestion!['options'] as List? ?? [];
    final labels = ['A', 'B', 'C', 'D'];
    final isLast = _totalAttempts == _totalQuestions - 1;

    return ScaleTransition(
      scale: _cardAnimation,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Question card ────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Orange badge counter (same as fluency's sentence counter)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF97316),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Question ${(_totalAttempts + 1).clamp(1, _totalQuestions)} of $_totalQuestions',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text('🧠', style: TextStyle(fontSize: 34)),
                  const SizedBox(height: 16),
                  // Animated question text — same as fluency
                  AnimatedTextKit(
                    key: ValueKey(_currentQuestion!['question_id']),
                    animatedTexts: [
                      TyperAnimatedText(
                        question,
                        textStyle: const TextStyle(
                          fontSize: 20,
                          height: 1.6,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E1B4B),
                          letterSpacing: 0.2,
                        ),
                        speed: const Duration(milliseconds: 30),
                      ),
                    ],
                    totalRepeatCount: 1,
                  ),
                  // Progress dots — same as fluency
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_totalQuestions, (i) {
                      Color dotColor;
                      if (i < _totalAttempts) {
                        dotColor = const Color(0xFF27AE60);
                      } else if (i == _totalAttempts) {
                        dotColor = const Color(0xFFF97316);
                      } else {
                        dotColor = const Color(0xFFE2E8F0);
                      }
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _totalAttempts ? 18 : 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: dotColor,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Section label — same style as fluency
            Row(
              children: [
                Container(
                  width: 4,
                  height: 18,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF97316), Color(0xFF27AE60)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Choose your answer',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ── Option cards ────────────────────────────────────────────────
            ...options.asMap().entries.map((entry) {
              final index = entry.key;
              final option = entry.value.toString();
              final isSelected = _selectedAnswer == option;
              final gradColors =
                  _optionGradients[index % _optionGradients.length];
              final accent = _optionAccents[index % _optionAccents.length];
              final lightAccent =
                  _optionLightAccents[index % _optionLightAccents.length];

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GestureDetector(
                  onTap: () => setState(() => _selectedAnswer = option),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: isSelected ? null : Colors.white,
                      gradient: isSelected
                          ? LinearGradient(
                              colors: gradColors,
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            )
                          : null,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? accent
                            : Colors.grey.shade200,
                        width: isSelected ? 2 : 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isSelected
                              ? accent.withValues(alpha: 0.22)
                              : Colors.black.withValues(alpha: 0.06),
                          blurRadius: isSelected ? 14 : 8,
                          spreadRadius: isSelected ? 1 : 0,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        // Letter badge
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isSelected ? accent : lightAccent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              labels[index % labels.length],
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: isSelected ? Colors.white : accent,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            option,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isSelected
                                  ? const Color(0xFF1E1B4B)
                                  : Colors.grey.shade700,
                            ),
                          ),
                        ),
                        if (isSelected)
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.check_rounded,
                                color: Colors.white, size: 18),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }),

            const SizedBox(height: 8),

            // ── Submit button — same full-width style as fluency's Next button
            AnimatedOpacity(
              opacity: _selectedAnswer != null ? 1.0 : 0.4,
              duration: const Duration(milliseconds: 200),
              child: GestureDetector(
                onTap: _selectedAnswer != null && !_isLoading
                    ? _checkAnswer
                    : null,
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF97316),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: _selectedAnswer != null
                        ? [
                            BoxShadow(
                              color: const Color(0xFFF97316)
                                  .withValues(alpha: 0.38),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : [],
                  ),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isLast
                              ? Icons.emoji_events_rounded
                              : Icons.send_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isLast ? 'Submit Final Answer' : 'Submit Answer',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ── Instruction step widget (same pattern as fluency) ──────────────────────────
class _InstructionStep extends StatelessWidget {
  final String num;
  final String text;
  const _InstructionStep({required this.num, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: const BoxDecoration(
              color: Color(0xFFFFEDD5),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                num,
                style: const TextStyle(
                  color: Color(0xFFF97316),
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 14, height: 1.4)),
          ),
        ],
      ),
    );
  }
}
