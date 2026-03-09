import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../services/language_notifier.dart';

class PronunciationGameScreen extends StatefulWidget {
  final int level;
  const PronunciationGameScreen({super.key, required this.level});

  @override
  State<PronunciationGameScreen> createState() =>
      _PronunciationGameScreenState();
}

class _PronunciationGameScreenState extends State<PronunciationGameScreen>
    with TickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  final FlutterSoundRecorder _audioRecorder = FlutterSoundRecorder();

  bool _isRecording = false;
  bool _isProcessing = false;
  String? _audioPath;

  // ── Level content ───────────────────────────────────────────────────────────

  // Sinhala word lists — word is Sinhala script, hint is Sinhala
  static const Map<int, List<Map<String, String>>> _levelWordsSi = {
    1: [
      {'word': 'අම්මා',  'hint': 'ඔබව බලා ගන්නා කාන්තාව',     'emoji': '👩'},
      {'word': 'ගෙදර',   'hint': 'ඔබ ජීවත් වෙන තැන',           'emoji': '🏠'},
      {'word': 'ජලය',    'hint': 'අපි බොන ද්‍රවය',              'emoji': '💧'},
      {'word': 'ගස',     'hint': 'කොළ සහ අතු ඇති ශාකය',        'emoji': '🌳'},
      {'word': 'බල්ලා',  'hint': 'ගෙදර සිටින විශ්වාසවන්ත සතා', 'emoji': '🐶'},
    ],
    2: [
      {'word': 'පාසල',   'hint': 'ඉගෙනීම ලබන ස්ථානය',         'emoji': '🏫'},
      {'word': 'පොත',    'hint': 'ඉගෙනීමට කියවන දෙය',          'emoji': '📖'},
      {'word': 'අහස',    'hint': 'හිරු සහ වලාකුළු ඇති ස්ථානය', 'emoji': '🌤️'},
      {'word': 'කිරි',   'hint': 'ගවයාගෙන් ලබන සුදු බීමය',     'emoji': '🥛'},
      {'word': 'මල',     'hint': 'ශාකයේ වර්ණවත් කොටස',         'emoji': '🌸'},
    ],
    3: [
      {'word': 'ආහාරය',  'hint': 'ශරීරයට ශක්තිය දෙන දෙය',     'emoji': '🍚'},
      {'word': 'රෑ',     'hint': 'හිරු නොපෙනෙන කාලය',          'emoji': '🌙'},
      {'word': 'දවස',    'hint': 'හිරු බැස ඇති කාලය',          'emoji': '🌞'},
      {'word': 'වැස්ස',  'hint': 'වලාකුළෙන් වැටෙන ජලය',        'emoji': '🌧️'},
      {'word': 'ළමයා',   'hint': 'කුඩා ශිෂ්‍යයෙකු',            'emoji': '👦'},
    ],
    4: [
      {'word': 'ගමනාගමන', 'hint': 'ස්ථාන අතර ගමන් කිරීම',    'emoji': '🚌'},
      {'word': 'රෝහල',    'hint': 'රෝගීන් ප්‍රතිකාර ලබන තැන', 'emoji': '🏥'},
      {'word': 'කළමනාකරු','hint': 'ව්‍යාපාරය කළමනාකරණය කරන',  'emoji': '👨‍💼'},
      {'word': 'ශිෂ්‍යයා', 'hint': 'පාසලේ ඉගෙන ගන්නා කෙනෙකු', 'emoji': '🎓'},
      {'word': 'ගොවිතැන',  'hint': 'ගොවියා කරන කෘෂිකර්ම',      'emoji': '🌾'},
    ],
    5: [
      {'word': 'සොබාදහම',  'hint': 'ස්වභාවධර්මය',                'emoji': '🌿'},
      {'word': 'ශිල්පය',   'hint': 'නිර්මාණශීලී කලාව',          'emoji': '🎨'},
      {'word': 'ගීතය',     'hint': 'රිද්මයකට ගායනා කරන දෙය',    'emoji': '🎵'},
      {'word': 'ක්‍රීඩාව', 'hint': 'ශරීරික ව්‍යායාම කෙළිය',     'emoji': '⚽'},
      {'word': 'හදවත',     'hint': 'ලේ පොම්ප කරන ශරීරාංගය',     'emoji': '❤️'},
    ],
    6: [
      {'word': 'ශිෂ්‍යත්වය', 'hint': 'ඉගෙනීමට ලබන ආධාරය',        'emoji': '📚'},
      {'word': 'නාගරික',    'hint': 'නගරයට අදාළ',                 'emoji': '🏙️'},
      {'word': 'ප්‍රජාව',   'hint': 'එකිනෙකා හා ජීවත් වන කණ්ඩායම','emoji': '👥'},
      {'word': 'ව්‍යාපාරය', 'hint': 'ආදායම ඉපැයෙන සේවාව',        'emoji': '🏢'},
      {'word': 'ශිෂ්ටාචාරය','hint': 'සංස්කෘතිය හා ශිෂ්ටකම',       'emoji': '🏛️'},
    ],
    7: [
      {'word': 'ප්‍රජාතන්ත්‍රය', 'hint': 'ජනතාවගේ ආණ්ඩු ක්‍රමය', 'emoji': '🗳️'},
      {'word': 'ජෛව විවිධත්වය', 'hint': 'ශාක හා සත්ත්ව විවිධත්වය','emoji': '🦋'},
      {'word': 'තාක්ෂණය',       'hint': 'විද්‍යාත්මක ක්‍රම භාවිතය',  'emoji': '💻'},
      {'word': 'දේශපාලනය',      'hint': 'රාජ්‍ය කළමනාකරණය',         'emoji': '🏛️'},
      {'word': 'ආර්ථිකය',       'hint': 'රටේ මුදල් සහ නිෂ්පාදනය',   'emoji': '💹'},
    ],
    8: [
      {'word': 'ජනාධිපතිවරණය', 'hint': 'ජනාධිපතිවරයා තෝරාගැනීම',   'emoji': '🗳️'},
      {'word': 'ශ්‍රී ලංකාව',  'hint': 'අපේ ලස්සන දූපත් රාජ්‍යය',  'emoji': '🇱🇰'},
      {'word': 'ශිෂ්‍ය නියෝජිත','hint': 'ශිෂ්‍යයන් නියෝජනය කරන',    'emoji': '🎓'},
      {'word': 'ජාතික ආර්ථිකය', 'hint': 'රටේ මුළු ආර්ථිකය',          'emoji': '💰'},
      {'word': 'ජල සම්පාදනය',   'hint': 'ජලය රැස් කිරීම',            'emoji': '💧'},
    ],
    9: [
      {'word': 'ජාතික සංස්කෘතිය','hint': 'රටේ සාම්ප්‍රදායික ශිෂ්ටාචාරය','emoji': '🎭'},
      {'word': 'ශිෂ්‍ය ව්‍යාපාරය','hint': 'ශිෂ්‍යයන්ගේ සංවිධානය',       'emoji': '📣'},
      {'word': 'ප්‍රාදේශීය සභාව', 'hint': 'දේශීය ආණ්ඩු ව්‍යුහය',         'emoji': '🏛️'},
      {'word': 'ශ්‍රී ලාංකේය',    'hint': 'ශ්‍රී ලංකාවට අයිති',          'emoji': '🇱🇰'},
      {'word': 'ජාතික අධ්‍යාපනය', 'hint': 'රටේ ඉගෙනීම් ක්‍රමය',         'emoji': '📚'},
    ],
    10: [
      {'word': 'ශ්‍රී ලාංකේය ශිෂ්‍ය', 'hint': 'ශ්‍රී ලංකාවේ ඉගෙන ගන්නා',     'emoji': '🎓'},
      {'word': 'ජාතික ශිෂ්‍යත්ව',     'hint': 'රාජ්‍ය ශිෂ්‍යත්ව ප්‍රදානය',  'emoji': '🏆'},
      {'word': 'ජාතික ව්‍යාපාර',       'hint': 'රාජ්‍ය ව්‍යාපෘති',            'emoji': '🏢'},
      {'word': 'ශ්‍රී ලාංකේය සංස්කෘතිය','hint': 'ශ්‍රී ලංකාවේ ශිෂ්ටාචාරය',  'emoji': '🎭'},
      {'word': 'ජාතික ප්‍රජාතන්ත්‍රය', 'hint': 'රාජ්‍ය ජනතාවගේ ශාසනය',       'emoji': '🗳️'},
    ],
  };

  static const Map<int, List<Map<String, String>>> _levelWords = {
    1: [
      {'word': 'cat',  'hint': 'A furry pet that meows',        'emoji': '🐱'},
      {'word': 'dog',  'hint': 'A loyal pet that barks',        'emoji': '🐶'},
      {'word': 'sun',  'hint': 'Shines bright in the sky',      'emoji': '☀️'},
      {'word': 'hat',  'hint': 'You wear it on your head',      'emoji': '🎩'},
      {'word': 'ball', 'hint': 'You kick or throw it',          'emoji': '⚽'},
    ],
    2: [
      {'word': 'fish', 'hint': 'Lives and swims in water',       'emoji': '🐟'},
      {'word': 'bird', 'hint': 'Has wings and can fly',          'emoji': '🐦'},
      {'word': 'tree', 'hint': 'Has leaves and branches',        'emoji': '🌳'},
      {'word': 'frog', 'hint': 'Jumps and lives near ponds',     'emoji': '🐸'},
      {'word': 'star', 'hint': 'Twinkles and shines at night',   'emoji': '⭐'},
    ],
    3: [
      {'word': 'apple', 'hint': 'A red or green round fruit',   'emoji': '🍎'},
      {'word': 'happy', 'hint': 'Feeling very good inside',     'emoji': '😊'},
      {'word': 'sunny', 'hint': 'Bright and full of sunshine',  'emoji': '🌤️'},
      {'word': 'candy', 'hint': 'A sweet sugary treat',         'emoji': '🍬'},
      {'word': 'puppy', 'hint': 'A young baby dog',             'emoji': '🐶'},
    ],
    4: [
      {'word': 'rabbit', 'hint': 'Hops around with long ears',      'emoji': '🐰'},
      {'word': 'garden', 'hint': 'Where flowers and plants grow',   'emoji': '🌸'},
      {'word': 'yellow', 'hint': 'The color of the sun',            'emoji': '💛'},
      {'word': 'purple', 'hint': 'A mix of red and blue',           'emoji': '💜'},
      {'word': 'basket', 'hint': 'Used to carry things around',     'emoji': '🧺'},
    ],
    5: [
      {'word': 'banana', 'hint': 'A long yellow curved fruit',         'emoji': '🍌'},
      {'word': 'animal', 'hint': 'A living creature like a lion',      'emoji': '🦁'},
      {'word': 'candle', 'hint': 'Gives light when you light it',      'emoji': '🕯️'},
      {'word': 'jungle', 'hint': 'A dense wild tropical forest',       'emoji': '🌿'},
      {'word': 'marble', 'hint': 'A small round glass ball toy',       'emoji': '🔮'},
    ],
    6: [
      {'word': 'rainbow',   'hint': 'A colorful arc after rain',           'emoji': '🌈'},
      {'word': 'dinosaur',  'hint': 'A huge prehistoric reptile',          'emoji': '🦕'},
      {'word': 'butterfly', 'hint': 'A colorful insect that flies',        'emoji': '🦋'},
      {'word': 'calendar',  'hint': 'Used to track days and months',       'emoji': '📅'},
      {'word': 'umbrella',  'hint': 'Keeps you dry in the rain',           'emoji': '☂️'},
    ],
    7: [
      {'word': 'elephant',  'hint': 'Large animal with a long trunk',      'emoji': '🐘'},
      {'word': 'chocolate', 'hint': 'A delicious sweet brown treat',       'emoji': '🍫'},
      {'word': 'beautiful', 'hint': 'Very pretty or attractive',           'emoji': '🌸'},
      {'word': 'adventure', 'hint': 'An exciting journey or trip',         'emoji': '🗺️'},
      {'word': 'wonderful', 'hint': 'Extremely good and pleasant',         'emoji': '✨'},
    ],
    8: [
      {'word': 'education',  'hint': 'The process of learning at school',       'emoji': '📚'},
      {'word': 'strawberry', 'hint': 'A small sweet red fruit',                 'emoji': '🍓'},
      {'word': 'helicopter', 'hint': 'A flying vehicle with spinning blades',   'emoji': '🚁'},
      {'word': 'crocodile',  'hint': 'A large reptile with sharp teeth',        'emoji': '🐊'},
      {'word': 'celebrate',  'hint': 'To mark a happy special occasion',        'emoji': '🎉'},
    ],
    9: [
      {'word': 'imagination',  'hint': 'The ability to picture things in your mind', 'emoji': '💭'},
      {'word': 'information',  'hint': 'Facts and details about something',           'emoji': '📋'},
      {'word': 'temperature',  'hint': 'How hot or cold something is',               'emoji': '🌡️'},
      {'word': 'comfortable',  'hint': 'Feeling very relaxed and at ease',           'emoji': '😌'},
      {'word': 'interesting',  'hint': 'Something that holds your attention',        'emoji': '🤔'},
    ],
    10: [
      {'word': 'communication',   'hint': 'Sharing information with others',            'emoji': '💬'},
      {'word': 'congratulations', 'hint': 'Said to celebrate success',                 'emoji': '🎊'},
      {'word': 'pronunciation',   'hint': 'The way a word is spoken aloud',            'emoji': '🗣️'},
      {'word': 'extraordinary',   'hint': 'Very unusual or remarkably special',        'emoji': '🌟'},
      {'word': 'responsibility',  'hint': 'Having a duty to do something important',   'emoji': '🤝'},
    ],
  };

  static const Map<int, int> _requiredCorrect = {
    1: 3, 2: 3, 3: 3, 4: 3, 5: 3,
    6: 3, 7: 4, 8: 4, 9: 4, 10: 4,
  };

  late List<Map<String, String>> _words;
  late String _language;
  int _currentWordIndex = 0;
  int _correctCount = 0;
  int _totalAttempts = 0;

  late AnimationController _pulseController;
  late AnimationController _cardController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _cardAnimation;

  static const List<List<Color>> _wordCardGradients = [
    [Color(0xFFB8F5D8), Color(0xFF93EAC0)],
    [Color(0xFFB8E8FF), Color(0xFF90D4F7)],
    [Color(0xFFFFE0B2), Color(0xFFFFCC80)],
    [Color(0xFFE8D5FF), Color(0xFFD4BAFF)],
    [Color(0xFFFFCDD2), Color(0xFFFFAB91)],
  ];

  static const List<Color> _wordCardAccents = [
    Color(0xFF27AE60),
    Color(0xFF2980B9),
    Color(0xFFE67E22),
    Color(0xFF9B59B6),
    Color(0xFFE74C3C),
  ];

  @override
  void initState() {
    super.initState();
    _language = LanguageNotifier.instance.value;
    final wordMap = _language == 'si' ? _levelWordsSi : _levelWords;
    _words = wordMap[widget.level] ?? wordMap[1]!;

    _initializeRecorder();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _pulseAnimation =
        Tween<double>(begin: 1.0, end: 1.12).animate(_pulseController);

    _cardController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _cardAnimation = CurvedAnimation(
      parent: _cardController,
      curve: Curves.easeOutBack,
    );
    _cardController.forward();
  }

  @override
  void dispose() {
    _audioRecorder.closeRecorder();
    _pulseController.dispose();
    _cardController.dispose();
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
          '${appDir.path}/pronunciation_${DateTime.now().millisecondsSinceEpoch}.wav';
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
    setState(() => _isProcessing = true);
    try {
      final audioFile = File(_audioPath!);
      final response = await _apiService.checkPronunciation(
        audioFile: audioFile,
        word: _words[_currentWordIndex]['word']!,
        language: _language,
      );

      final isCorrect = response['is_correct'] ?? false;
      final phonemeAccuracy = (response['phoneme_accuracy'] ?? 0.0) as num;
      final feedback =
          response['feedback'] as String? ?? (isCorrect ? 'Great job!' : 'Try again!');
      final phonemeResults =
          (response['phoneme_results'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      final transcription = response['transcription'] as String? ?? '';

      setState(() {
        _totalAttempts++;
        if (isCorrect) _correctCount++;
      });

      if (mounted) {
        final allDone = _totalAttempts >= _words.length;
        _showPhonemeDialog(
          isCorrect: isCorrect,
          phonemeAccuracy: phonemeAccuracy.toDouble(),
          feedback: feedback,
          phonemeResults: phonemeResults,
          transcription: transcription,
          onContinue: () {
            if (allDone) {
              _showLevelCompleteDialog();
            } else {
              _nextWord();
            }
          },
        );
      }
    } catch (e) {
      _showErrorDialog('Failed to check pronunciation: $e');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  void _showPhonemeDialog({
    required bool isCorrect,
    required double phonemeAccuracy,
    required String feedback,
    required List<Map<String, dynamic>> phonemeResults,
    required String transcription,
    required VoidCallback onContinue,
  }) {
    final accent = _wordCardAccents[_currentWordIndex % _wordCardAccents.length];

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Result icon
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: isCorrect
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFEE2E2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isCorrect
                      ? Icons.check_circle_rounded
                      : Icons.refresh_rounded,
                  color: isCorrect
                      ? const Color(0xFF16A34A)
                      : const Color(0xFFDC2626),
                  size: 38,
                ),
              ),
              const SizedBox(height: 14),

              // Feedback text
              Text(
                feedback,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: isCorrect
                      ? const Color(0xFF16A34A)
                      : const Color(0xFFDC2626),
                ),
              ),
              const SizedBox(height: 6),

              // Accuracy score pill
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Phoneme accuracy: ${(phonemeAccuracy * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: accent,
                  ),
                ),
              ),

              // Phoneme chips (only when we have phoneme data)
              if (phonemeResults.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Sound-by-sound breakdown:',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: phonemeResults.map((ph) {
                    final correct = ph['correct'] as bool? ?? false;
                    final phoneme = ph['phoneme'] as String? ?? '';
                    final spoken = ph['spoken'] as String?;
                    return Tooltip(
                      message: spoken != null && !correct
                          ? 'You said: $spoken'
                          : correct
                              ? 'Correct!'
                              : 'Missing',
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: correct
                              ? const Color(0xFFDCFCE7)
                              : const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: correct
                                ? const Color(0xFF86EFAC)
                                : const Color(0xFFFCA5A5),
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          phoneme,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: correct
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFDC2626),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],

              // What you said
              if (transcription.isNotEmpty) ...[
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.hearing_rounded,
                        size: 15, color: Colors.black38),
                    const SizedBox(width: 5),
                    Text(
                      'Heard: "$transcription"',
                      style: const TextStyle(
                          fontSize: 13, color: Colors.black45),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 22),

              // Continue button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    onContinue();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        isCorrect ? const Color(0xFF22C55E) : accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: Text(
                    isCorrect ? 'Next Word' : 'Try Again',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _nextWord() {
    _cardController.reset();
    setState(() {
      _currentWordIndex++;
      _audioPath = null;
    });
    _cardController.forward();
  }

  int _calcStars() {
    if (_correctCount >= _words.length) return 3;
    if (_correctCount >= _words.length - 1) return 2;
    return 1;
  }

  Future<void> _showLevelCompleteDialog() async {
    final required = _requiredCorrect[widget.level] ?? 3;
    final passed = _correctCount >= required;
    final stars = passed ? _calcStars() : 0;
    if (passed) {
      final score = (_correctCount / _words.length) * 100;
      final prefs = await SharedPreferences.getInstance();
      final playerName = prefs.getString('player_name') ?? 'Player';
      _apiService.saveScore(
        playerName: playerName,
        gameType: 'pronunciation',
        level: widget.level,
        score: score,
      );
    }
    if (!mounted) return;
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
                  ? 'You said $_correctCount / ${_words.length} words correctly!'
                  : 'You got $_correctCount / ${_words.length}. Need $required to pass.',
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
                '$_correctCount / ${_words.length} correct',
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
                  _currentWordIndex = 0;
                  _correctCount = 0;
                  _totalAttempts = 0;
                  _audioPath = null;
                });
                _cardController.reset();
                _cardController.forward();
              },
              child: const Text('Try Again'),
            ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext); // dismiss dialog
              navigator.pop(stars);         // return stars (0 = fail) to level map
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: passed
                  ? const Color(0xFF22C55E)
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

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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

  @override
  Widget build(BuildContext context) {
    final currentWord = _words[_currentWordIndex];
    final accentIndex = _currentWordIndex % _wordCardAccents.length;
    final accent = _wordCardAccents[accentIndex];
    final gradColors = _wordCardGradients[accentIndex];

    return Scaffold(
      backgroundColor: const Color(0xFFF5FFF8),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFEFFAF2),
              Color(0xFFF5F0FF),
              Color(0xFFFFF8F0),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(accent),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Column(
                    children: [
                      _buildWordCard(currentWord, accent, gradColors),
                      const SizedBox(height: 20),
                      _buildHintCard(currentWord, accent, gradColors),
                      const SizedBox(height: 32),
                      _isProcessing
                          ? _buildProcessingCard()
                          : _buildRecordSection(accent),
                    ],
                  ),
                ),
              ),
              _buildLevelProgressBar(accent),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────────────────────────
  Widget _buildHeader(Color accent) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.15),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child:
                  Icon(Icons.arrow_back_ios_new, color: accent, size: 18),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pronunciation Practice',
                  style: TextStyle(
                    color: Color(0xFF2C2C54),
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Say the word out loud!',
                  style:
                      TextStyle(color: Colors.grey.shade500, fontSize: 12),
                ),
              ],
            ),
          ),
          // Level badge
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [accent, accent.withValues(alpha: 0.7)],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.35),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ],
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
        ],
      ),
    );
  }

  // ── Word card ────────────────────────────────────────────────────────────────
  Widget _buildWordCard(
      Map<String, String> word, Color accent, List<Color> gradColors) {
    return ScaleTransition(
      scale: _cardAnimation,
      child: Container(
        margin: const EdgeInsets.only(top: 16),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.18),
              blurRadius: 20,
              spreadRadius: 2,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            // Word counter pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: gradColors),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.record_voice_over_rounded,
                      color: accent, size: 14),
                  const SizedBox(width: 5),
                  Text(
                    'Word ${_currentWordIndex + 1} of ${_words.length}',
                    style: TextStyle(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(word['emoji'] ?? '🔤',
                style: const TextStyle(fontSize: 52)),
            const SizedBox(height: 12),
            Text(
              word['word']!,
              style: TextStyle(
                fontSize: 44,
                fontWeight: FontWeight.bold,
                color: accent,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                word['word']!.length.clamp(0, 8),
                (i) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.3 + (i % 3) * 0.2),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Hint card ────────────────────────────────────────────────────────────────
  Widget _buildHintCard(
      Map<String, String> word, Color accent, List<Color> gradColors) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            gradColors[0].withValues(alpha: 0.6),
            gradColors[1].withValues(alpha: 0.6),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: accent.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Row(
        children: [
          Icon(Icons.lightbulb_rounded, color: accent, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              word['hint']!,
              style: TextStyle(
                fontSize: 15,
                fontStyle: FontStyle.italic,
                color: accent.withValues(alpha: 0.85),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Record section ───────────────────────────────────────────────────────────
  Widget _buildRecordSection(Color accent) {
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: EdgeInsets.all(_isRecording ? 14 : 0),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color:
                _isRecording ? const Color(0xFFFFCDD2) : Colors.transparent,
          ),
          child: GestureDetector(
            onTapDown: (_) => _startRecording(),
            onTapUp: (_) => _stopRecording(),
            onTapCancel: () => _stopRecording(),
            child: _isRecording
                ? ScaleTransition(
                    scale: _pulseAnimation,
                    child: _buildMicButton(accent),
                  )
                : _buildMicButton(accent),
          ),
        ),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            _isRecording ? 'Release to stop' : 'Press & hold to record',
            key: ValueKey(_isRecording),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: _isRecording
                  ? const Color(0xFFE74C3C)
                  : Colors.grey.shade500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMicButton(Color accent) {
    return Container(
      width: 130,
      height: 130,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: _isRecording
              ? [const Color(0xFFE74C3C), const Color(0xFFFF6B6B)]
              : [accent, accent.withValues(alpha: 0.7)],
        ),
        boxShadow: [
          BoxShadow(
            color: (_isRecording ? const Color(0xFFE74C3C) : accent)
                .withValues(alpha: 0.4),
            blurRadius: 24,
            spreadRadius: _isRecording ? 8 : 4,
          ),
        ],
      ),
      child: Icon(
        _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
        size: 56,
        color: Colors.white,
      ),
    );
  }

  Widget _buildProcessingCard() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withValues(alpha: 0.1),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),
      child: const Column(
        children: [
          CircularProgressIndicator(
            strokeWidth: 3,
            valueColor:
                AlwaysStoppedAnimation<Color>(Color(0xFF27AE60)),
          ),
          SizedBox(height: 16),
          Text(
            'Checking pronunciation...',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF27AE60),
            ),
          ),
        ],
      ),
    );
  }

  // ── Level progress bar (replaces stats bar) ─────────────────────────────────
  Widget _buildLevelProgressBar(Color accent) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.1),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.mic_rounded, color: accent, size: 16),
              const SizedBox(width: 8),
              Text('Progress',
                  style: TextStyle(
                      color: Colors.grey.shade500, fontSize: 11)),
              const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: _totalAttempts / _words.length,
                    minHeight: 8,
                    backgroundColor: Colors.grey.shade100,
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$_totalAttempts / ${_words.length}',
                style: TextStyle(
                  color: accent,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _statItem(
                icon: Icons.check_circle_rounded,
                value: '$_correctCount',
                label: 'Correct',
                color: const Color(0xFF27AE60),
                bg: const Color(0xFFB8F5D8),
              ),
              _statItem(
                icon: Icons.flag_rounded,
                value: '$_totalAttempts',
                label: 'Words done',
                color: const Color(0xFF9B59B6),
                bg: const Color(0xFFE8D5FF),
              ),
              _statItem(
                icon: Icons.stars_rounded,
                value: '${_requiredCorrect[widget.level] ?? 3}',
                label: 'Need correct',
                color: const Color(0xFFE67E22),
                bg: const Color(0xFFFFE0B2),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statItem({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    required Color bg,
  }) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                )),
            Text(label,
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 11,
                )),
          ],
        ),
      ],
    );
  }
}
