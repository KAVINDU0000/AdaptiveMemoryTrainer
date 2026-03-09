import 'dart:typed_data';

import 'emotion_service_stub.dart'
    if (dart.library.ffi) 'emotion_service_native.dart';

class EmotionService {
  final EmotionServiceImpl _impl = EmotionServiceImpl();

  List<String> get labels => _impl.labels;

  Future<void> loadModel() => _impl.loadModel();

  Future<String> predictFromBytes(Uint8List imageBytes) =>
      _impl.predictFromBytes(imageBytes);
}
