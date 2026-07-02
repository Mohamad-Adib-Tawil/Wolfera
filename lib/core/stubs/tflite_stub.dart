// Stub for tflite_flutter on web — all calls are no-ops / throw UnsupportedError.
// The real package is only linked on Android/iOS via conditional import.

class Interpreter {
  static Future<Interpreter> fromAsset(String assetPath) async {
    throw UnsupportedError('TFLite is not supported on this platform');
  }

  Tensor getInputTensor(int index) {
    throw UnsupportedError('TFLite is not supported on this platform');
  }

  Tensor getOutputTensor(int index) {
    throw UnsupportedError('TFLite is not supported on this platform');
  }

  void run(Object input, Object output) {
    throw UnsupportedError('TFLite is not supported on this platform');
  }

  void close() {}
}

class Tensor {
  List<int> get shape => [];
}
