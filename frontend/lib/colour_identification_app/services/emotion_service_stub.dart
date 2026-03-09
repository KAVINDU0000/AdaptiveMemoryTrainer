import 'dart:typed_data';

class EmotionServiceImpl {
  final List<String> labels = [
    'angry',
    'disgust',
    'fear',
    'happy',
    'neutral',
    'sad',
    'surprise',
  ];

  Future<void> loadModel() async {}

  Future<String> predictFromBytes(Uint8List imageBytes) async {
    return 'neutral';
  }
}
