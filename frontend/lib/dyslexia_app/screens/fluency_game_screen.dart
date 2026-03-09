import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../services/language_notifier.dart';

class FluencyGameScreen extends StatefulWidget {
  final int level;
  const FluencyGameScreen({super.key, required this.level});

  @override
  State<FluencyGameScreen> createState() => _FluencyGameScreenState();
}

class _FluencyGameScreenState extends State<FluencyGameScreen>
    with TickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  final FlutterSoundRecorder _audioRecorder = FlutterSoundRecorder();

  bool _isRecording = false;
  bool _isProcessing = false;
  String? _audioPath;

  // ── Level content ──────────────────────────────────────────────────────────

  static const Map<int, List<String>> _levelSentencesSi = {
    1:  ['මම බල්ලා දකිමි.', 'ළමයා දුවනවා.', 'ගස් ඉහළ තිබේ.'],
    2:  ['පාසලේ ළමයින් ක්‍රීඩා කරති.', 'අම්මා ආහාර පිළිස්සුවාය.', 'ජලය බොන්න හොඳය.'],
    3:  ['හිරු ආලෝකය ශක්තිය දෙයි.', 'ළදරුවා ගෙදර සිනාසෙයි.', 'බල්ලා උද්‍යානයේ දිවෙයි.'],
    4:  ['ශිෂ්‍යයා පාසලෙන් ගෙදර ආවේය.', 'කුරුළු ගීතය ගයයි.', 'ගොවිතැන් කිරීම ලාංකේය ජීවිතය.'],
    5:  ['ළමයින් ක්‍රීඩා ගොවිතැනක් කළ හ.', 'ශ්‍රී ලංකාව ලස්සන රටකි.', 'සොබාදහම ආරක්ෂා කරමු.'],
    6:  ['ශිෂ්‍යයා ගණිතය ඉගෙන ගනී.', 'ශ්‍රී ලාංකේය ශිෂ්ටාචාරය ඉතා පැරණිය.', 'නාගරිකයින් ප්‍රජා සේවය කරති.'],
    7:  ['ජාතික ශිෂ්‍යත්වය ලැබීම ශ්‍රේෂ්ඨය.', 'ව්‍යාපාරය ශක්තිමත් ආර්ථිකයක් ගොඩනගයි.', 'ශිෂ්ටාචාරය ජනතාව එකිනෙකා හා බැඳ ගනී.'],
    8:  ['ශ්‍රී ලාංකේය ශිෂ්‍යයා ජාතික ශිෂ්‍ය නියෝජිතය.', 'ශ්‍රී ලාංකේය ශිෂ්ටාචාරය ලෝකයේ ප්‍රසිද්ධය.', 'ශිෂ්‍ය ව්‍යාපාරය ශ්‍රේෂ්ඨ ජාතික සේවයකි.'],
    9:  ['ජාතික ශිෂ්‍ය ව්‍යාපාරය ශ්‍රී ලාංකේය ශිෂ්‍යයන් ශක්තිමත් කරයි.', 'ශ්‍රී ලාංකේය ජාතික ශිෂ්ටාචාරය ලොව ආදර්ශය.', 'ශිෂ්‍ය ශිෂ්‍යාවන් ජාතිය ගොඩනගා ගනී.'],
    10: ['ශ්‍රී ලාංකේය ශිෂ්‍ය ශිෂ්‍යාවෝ ජාතික ශිෂ්‍ය ව්‍යාපාරයේ ශ්‍රේෂ්ඨ නියෝජිතයෝය.', 'ශිෂ්‍ය ශිෂ්‍යාවන් ශ්‍රී ලාංකේය ශිෂ්ටාචාරය ජාතික මට්ටමින් ප්‍රවර්ධනය කරති.', 'ශ්‍රී ලාංකේය ජාතික ශිෂ්‍ය ව්‍යාපාරය ශ්‍රේෂ්ඨ ජාතික ශිෂ්ටාචාරය ලොවට ගෙනයයි.'],
  };

  static const Map<int, List<String>> _levelSentences = {
    1: ['I see a cat.', 'The dog is big.', 'She can run.'],
    2: ['The cat sat on the mat.', 'I can run and jump fast.', 'He has a big red ball.'],
    3: ['The sun is bright and warm today.', 'My dog likes to play in the park.', 'She went to the store for some milk.'],
    4: ['She went to the store to buy fresh milk.', 'The little bird sings a happy song.', 'He played with his toys all day long.'],
    5: ['We played outside until the sun went down.', 'The children read books in the quiet library.', 'My mom made a cake for my birthday today.'],
    6: ['The quick brown fox jumps over the lazy dog.', 'She found a beautiful shell on the sandy beach.', 'The boy ran fast to catch the yellow bus today.'],
    7: ['He ran as fast as he could to catch the school bus.', 'The bird sang a sweet song early in the morning.', 'Reading books every day helps you learn many new things.'],
    8: ['The bright stars in the night sky make me feel amazed.', 'She discovered a new path through the forest on her walk.', 'The curious monkey climbed the tall tree to find some fruit.'],
    9: ['My favorite thing to do in summer is swimming in the cool lake.', 'The brave little girl was not afraid to try something completely new today.', 'Every morning I wake up feeling happy and ready for a brand new adventure.'],
    10: ['Learning to read well opens many doors and helps you achieve your biggest dreams.', 'The young explorer discovered an ancient map that led to a hidden treasure chest.', 'Reading every day makes you smarter and helps you understand the wonderful world better.'],
  };

  // Minimum average score needed to pass each level
  static const Map<int, int> _levelThresholds = {
    1: 35, 2: 40, 3: 45, 4: 50, 5: 55,
    6: 55, 7: 60, 8: 60, 9: 65, 10: 65,
  };

  late List<String> _sentences;
  late String _language;
  int _currentSentenceIndex = 0;
  Map<String, dynamic>? _result;
  final List<double> _levelScores = [];

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _language = LanguageNotifier.instance.value;
    final sentMap = _language == 'si' ? _levelSentencesSi : _levelSentences;
    _sentences = sentMap[widget.level] ?? sentMap[1]!;
    _initializeRecorder();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnimation =
        Tween<double>(begin: 1.0, end: 1.14).animate(_pulseController);
  }

  @override
  void dispose() {
    _audioRecorder.closeRecorder();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _initializeRecorder() async {
    await Permission.microphone.request();
    await Permission.storage.request();
    await _audioRecorder.openRecorder();
  }

  Future<void> _startRecording() async {
    try {
      final Directory appDir = await getApplicationDocumentsDirectory();
      _audioPath =
          '${appDir.path}/recording_${DateTime.now().millisecondsSinceEpoch}.wav';
      await _audioRecorder.startRecorder(
          toFile: _audioPath, codec: Codec.pcm16WAV);
      setState(() => _isRecording = true);
    } catch (e) {
      _showErrorDialog('Failed to start recording: $e');
    }
  }

  Future<void> _stopRecording() async {
    try {
      await _audioRecorder.stopRecorder();
      setState(() => _isRecording = false);
      if (_audioPath != null) _processRecording();
    } catch (e) {
      _showErrorDialog('Failed to stop recording: $e');
    }
  }

  Future<void> _processRecording() async {
    setState(() {
      _isProcessing = true;
      _result = null;
    });
    try {
      final audioFile = File(_audioPath!);
      final response = await _apiService.checkFluency(
        audioFile: audioFile,
        expectedText: _sentences[_currentSentenceIndex],
        language: _language,
      );
      final score = (response['score'] ?? 0).toDouble();
      _levelScores.add(score);
      setState(() => _result = response);
    } catch (e) {
      _showErrorDialog('Failed to process recording: $e');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  bool get _isLastSentence =>
      _currentSentenceIndex == _sentences.length - 1;

  bool get _hasRecordedCurrent =>
      _result != null && _levelScores.length == _currentSentenceIndex + 1;

  void _nextSentence() {
    if (_isLastSentence) {
      _finishLevel();
    } else {
      setState(() {
        _currentSentenceIndex++;
        _result = null;
        _audioPath = null;
      });
    }
  }

  int _calcStars(double avg, int threshold) {
    if (avg >= threshold + 20) return 3;
    if (avg >= threshold + 10) return 2;
    return 1;
  }

  Future<void> _finishLevel() async {
    final avg =
        _levelScores.reduce((a, b) => a + b) / _levelScores.length;
    final threshold = _levelThresholds[widget.level] ?? 50;
    final passed = avg >= threshold;
    final stars = passed ? _calcStars(avg, threshold) : 0;
    if (passed) {
      final prefs = await SharedPreferences.getInstance();
      final playerName = prefs.getString('player_name') ?? 'Player';
      _apiService.saveScore(
        playerName: playerName,
        gameType: 'fluency',
        level: widget.level,
        score: avg,
      );
    }
    _showLevelCompleteDialog(passed, avg, stars);
  }

  void _showLevelCompleteDialog(bool passed, double avgScore, int stars) {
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
              passed ? 'Great reading!' : 'You need a higher score to pass.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: passed
                    ? const Color(0xFFDCFCE7)
                    : const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Avg score: ${avgScore.round()} / 100',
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
                setState(() {
                  _currentSentenceIndex = 0;
                  _levelScores.clear();
                  _result = null;
                  _audioPath = null;
                });
              },
              child: const Text('Try Again'),
            ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext); // dismiss dialog
              navigator.pop(stars);         // return stars (0 = fail) to level map
            },
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  passed ? const Color(0xFF7C3AED) : const Color(0xFF6B7280),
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
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.info_outline_rounded,
                color: Color(0xFF7C3AED), size: 22),
            SizedBox(width: 10),
            Text('How to Play'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _InstructionStep(num: '1', text: 'Read the sentence shown clearly'),
            _InstructionStep(num: '2', text: 'Press & hold the mic button'),
            _InstructionStep(num: '3', text: 'Release when finished speaking'),
            _InstructionStep(
                num: '4', text: 'Score all sentences to complete the level'),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7C3AED),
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
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: const Text('Oops!'),
        content: Text(message),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK')),
        ],
      ),
    );
  }

  Color _getScoreColor(double score) {
    if (score >= 80) return const Color(0xFF22C55E);
    if (score >= 60) return const Color(0xFFF97316);
    return const Color(0xFFEF4444);
  }

  String _getScoreMessage(double score) {
    if (score >= 80) return 'Excellent!';
    if (score >= 60) return 'Good job!';
    if (score >= 40) return 'Keep going!';
    return 'Try again!';
  }

  String _getScoreEmoji(double score) {
    if (score >= 80) return '🌟';
    if (score >= 60) return '👍';
    if (score >= 40) return '💪';
    return '🔁';
  }

  String _getSpeedLabel(double wpm) {
    if (wpm <= 0) return 'No speech';
    if (wpm < 60) return 'Too slow';
    if (wpm <= 80) return 'A bit slow';
    if (wpm <= 120) return 'Great pace!';
    if (wpm <= 150) return 'A bit fast';
    return 'Too fast';
  }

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
              Color(0xFFF5F3FF),
              Color(0xFFEDE9FE),
              Color(0xFFDDD6FE),
              Color(0xFFBFDBFE),
            ],
            stops: [0.0, 0.3, 0.65, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildSentenceCard(),
                      const SizedBox(height: 36),
                      _buildRecordSection(),
                      if (_isProcessing) ...[
                        const SizedBox(height: 24),
                        _buildProcessingCard(),
                      ],
                      if (_result != null) _buildResultWidget(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────────────────────────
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
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                    color: const Color(0xFF7C3AED).withValues(alpha: 0.35),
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
                  color: Color(0xFF7C3AED), size: 16),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '📖 Reading Fluency',
                  style: TextStyle(
                    color: Color(0xFF3B0764),
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Practice makes perfect!',
                  style: TextStyle(
                    color: Color(0xFF7C3AED),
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
              color: const Color(0xFF7C3AED),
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
          GestureDetector(
            onTap: _showInstructions,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                    color: const Color(0xFF7C3AED), width: 1.5),
              ),
              child: const Icon(Icons.info_outline_rounded,
                  color: Color(0xFF7C3AED), size: 20),
            ),
          ),
        ],
      ),
    );
  }

  // ── Sentence card ────────────────────────────────────────────────────────
  Widget _buildSentenceCard() {
    return Container(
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
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Sentence counter badge (orange)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF97316),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Sentence ${_currentSentenceIndex + 1} of ${_sentences.length}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text('📖', style: TextStyle(fontSize: 34)),
          const SizedBox(height: 16),
          AnimatedTextKit(
            key: ValueKey(_currentSentenceIndex),
            animatedTexts: [
              TyperAnimatedText(
                _sentences[_currentSentenceIndex],
                textStyle: const TextStyle(
                  fontSize: 22,
                  height: 1.65,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E1B4B),
                  letterSpacing: 0.2,
                ),
                speed: const Duration(milliseconds: 40),
              ),
            ],
            totalRepeatCount: 1,
          ),
          // Level progress dots
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_sentences.length, (i) {
              Color dotColor;
              if (i < _levelScores.length) {
                dotColor = _getScoreColor(_levelScores[i]);
              } else if (i == _currentSentenceIndex) {
                dotColor = const Color(0xFF7C3AED);
              } else {
                dotColor = const Color(0xFFE2E8F0);
              }
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: i == _currentSentenceIndex ? 18 : 10,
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
    );
  }

  // ── Record section ──────────────────────────────────────────────────────────
  Widget _buildRecordSection() {
    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTapDown: (_) => _startRecording(),
            onTapUp: (_) => _stopRecording(),
            onTapCancel: () => _stopRecording(),
            child: _isRecording
                ? ScaleTransition(
                    scale: _pulseAnimation, child: _buildMicButton())
                : _buildMicButton(),
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                _isRecording
                    ? '🎤 Release to stop'
                    : '🎤 Press and hold to record',
                key: ValueKey(_isRecording),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF7C3AED),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMicButton() {
    return Container(
      width: 160,
      height: 160,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _isRecording ? Colors.red.shade500 : const Color(0xFF3B82F6),
        boxShadow: [
          BoxShadow(
            color: (_isRecording ? Colors.red : const Color(0xFF3B82F6))
                .withValues(alpha: 0.4),
            blurRadius: 36,
            spreadRadius: _isRecording ? 10 : 4,
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
            size: 68,
            color: Colors.white,
          ),
          if (_isRecording) ...[
            const SizedBox(height: 4),
            Shimmer.fromColors(
              baseColor: Colors.white60,
              highlightColor: Colors.white,
              child: const Text(
                'REC',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Processing card ────────────────────────────────────────────────────────
  Widget _buildProcessingCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const CircularProgressIndicator(
            strokeWidth: 3,
            color: Color(0xFF7C3AED),
          ),
          const SizedBox(height: 20),
          Shimmer.fromColors(
            baseColor: const Color(0xFF7C3AED),
            highlightColor: const Color(0xFFDDD6FE),
            child: const Text(
              '✨ Analyzing your reading...',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF7C3AED),
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Checking pronunciation and speed',
            style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
          ),
        ],
      ),
    );
  }

  // ── Result widget ──────────────────────────────────────────────────────────
  Widget _buildResultWidget() {
    final score = (_result!['score'] ?? 0).toDouble();
    final pronunciationScore =
        (_result!['pronunciation_score'] ?? score).toDouble();
    final speedScore = (_result!['speed_score'] ?? 0).toDouble();
    final wpm = (_result!['wpm'] ?? 0) as num;
    final transcription = _result!['transcription'] ?? '';
    final feedback = (_result!['feedback'] ?? []) as List;

    final isLast = _isLastSentence && _hasRecordedCurrent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),

        // Overall score
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.07),
                blurRadius: 14,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Text(_getScoreEmoji(score),
                  style: const TextStyle(fontSize: 44)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getScoreMessage(score),
                      style: const TextStyle(
                        color: Color(0xFF1E1B4B),
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Score: ${score.round()} / 100',
                      style: const TextStyle(
                          color: Color(0xFF6B7280), fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: score / 100,
                        minHeight: 8,
                        backgroundColor: const Color(0xFFEDE9FE),
                        valueColor: AlwaysStoppedAnimation<Color>(
                            _getScoreColor(score)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Metric cards
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                label: 'Pronunciation',
                value: '${pronunciationScore.round()}',
                unit: '/ 100',
                icon: Icons.record_voice_over_rounded,
                score: pronunciationScore,
                subtitle: _getScoreMessage(pronunciationScore),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                label: 'Reading Speed',
                value: '${wpm.round()}',
                unit: 'WPM',
                icon: Icons.speed_rounded,
                score: speedScore,
                subtitle: _getSpeedLabel(wpm.toDouble()),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // What you said
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.record_voice_over_rounded,
                      color: Color(0xFF7C3AED), size: 17),
                  SizedBox(width: 8),
                  Text('What you said:',
                      style: TextStyle(
                          color: Color(0xFF1E1B4B),
                          fontSize: 14,
                          fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F3FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  transcription.isNotEmpty ? transcription : 'No speech detected',
                  style: TextStyle(
                    fontSize: 14,
                    color: transcription.isNotEmpty
                        ? const Color(0xFF1E1B4B)
                        : const Color(0xFF9CA3AF),
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Word analysis
        if (feedback.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.analytics_rounded,
                        color: Color(0xFF7C3AED), size: 17),
                    SizedBox(width: 8),
                    Text('Word Analysis:',
                        style: TextStyle(
                            color: Color(0xFF1E1B4B),
                            fontSize: 14,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: feedback.map<Widget>((item) {
                    final word = item['word'] ?? '';
                    final isCorrect = item['correct'] ?? false;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isCorrect
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isCorrect
                              ? const Color(0xFF22C55E)
                              : const Color(0xFFEF4444),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isCorrect
                                ? Icons.check_circle_rounded
                                : Icons.cancel_rounded,
                            size: 14,
                            color: isCorrect
                                ? const Color(0xFF22C55E)
                                : const Color(0xFFEF4444),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            word,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: isCorrect
                                  ? const Color(0xFF166534)
                                  : const Color(0xFF991B1B),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 24),

        // Next / Finish button
        GestureDetector(
          onTap: _nextSentence,
          child: Container(
            height: 56,
            decoration: BoxDecoration(
              color: isLast
                  ? const Color(0xFF22C55E)
                  : const Color(0xFF7C3AED),
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: (isLast
                          ? const Color(0xFF22C55E)
                          : const Color(0xFF7C3AED))
                      .withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isLast
                        ? Icons.emoji_events_rounded
                        : Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isLast ? 'Finish Level' : 'Next Sentence',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildMetricCard({
    required String label,
    required String value,
    required String unit,
    required IconData icon,
    required double score,
    required String subtitle,
  }) {
    final color = _getScoreColor(score);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF7C3AED), size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF6B7280),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(value,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E1B4B),
                  )),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(unit,
                    style: const TextStyle(
                        fontSize: 12, color: Color(0xFF9CA3AF))),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(subtitle,
              style: TextStyle(
                  fontSize: 11, color: color, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (score / 100).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: const Color(0xFFEDE9FE),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}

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
              color: Color(0xFFEDE9FE),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(num,
                  style: const TextStyle(
                    color: Color(0xFF7C3AED),
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  )),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
              child: Text(text,
                  style: const TextStyle(fontSize: 14, height: 1.4))),
        ],
      ),
    );
  }
}
