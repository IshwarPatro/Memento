import 'package:flutter/foundation.dart';
import 'package:flutter_gemma/flutter_gemma.dart';

/// On-device Edge AI service powered by LiteRT-LM / Gemma 4B (`flutter_gemma`).
/// Handles installing `.litertlm` / `.task` / `.bin` models from local storage or URL
/// and executing private offline text, image, and audio inference.
class EdgeAIService extends ChangeNotifier {
  EdgeAIService._();
  static final EdgeAIService instance = EdgeAIService._();

  bool _initialized = false;
  bool _hasActiveModel = false;
  bool _isInstalling = false;
  int _downloadProgress = 0;
  String _statusMessage = 'Gemma 4B not installed (using Cloud fallback)';
  String? _activeModelLabel;
  InferenceModel? _activeModel;

  bool get isReady => _hasActiveModel;
  bool get isInstalling => _isInstalling;
  int get downloadProgress => _downloadProgress;
  String get statusMessage => _statusMessage;
  String get activeModelLabel => _activeModelLabel ?? 'Gemma 4B (LiteRT-LM)';

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await FlutterGemma.initialize();
      _initialized = true;
      _hasActiveModel = FlutterGemma.hasActiveModel();
      if (_hasActiveModel) {
        _statusMessage = 'On-device Gemma 4B ready (LiteRT-LM)';
      }
      notifyListeners();
    } catch (e) {
      debugPrint('[Memento EdgeAI] init skipped: $e');
    }
  }

  ModelType _detectModelType(String pathOrUrl) {
    final lower = pathOrUrl.toLowerCase();
    if (lower.contains('qwen')) return ModelType.qwen;
    if (lower.contains('deepseek')) return ModelType.deepSeek;
    if (lower.contains('llama')) return ModelType.llama;
    return ModelType.gemmaIt;
  }

  Future<void> installFromLocalFile(String filePath) async {
    await initialize();
    _isInstalling = true;
    _downloadProgress = 0;
    _statusMessage = 'Loading local on-device model...';
    notifyListeners();

    try {
      final isBinary = filePath.toLowerCase().endsWith('.bin');
      await FlutterGemma.installModel(
        modelType: _detectModelType(filePath),
        fileType: isBinary ? ModelFileType.binary : ModelFileType.task,
      ).fromFile(filePath).install();

      _hasActiveModel = true;
      _activeModelLabel = filePath.split('/').last;
      _activeModel = null;
      _downloadProgress = 100;
      _statusMessage = 'Installed local model: $_activeModelLabel';
    } catch (e) {
      _statusMessage = 'Model load failed: $e';
      rethrow;
    } finally {
      _isInstalling = false;
      notifyListeners();
    }
  }

  Future<void> installFromNetwork({
    required String url,
    String? huggingFaceToken,
  }) async {
    await initialize();
    _isInstalling = true;
    _downloadProgress = 0;
    _statusMessage = 'Downloading on-device LiteRT-LM model...';
    notifyListeners();

    try {
      final isBinary = url.toLowerCase().contains('.bin');
      final modelType = _detectModelType(url);
      await FlutterGemma.installModel(
        modelType: modelType,
        fileType: isBinary ? ModelFileType.binary : ModelFileType.task,
      )
          .fromNetwork(url, token: huggingFaceToken)
          .withProgress((progress) {
        _downloadProgress = progress;
        _statusMessage = 'Downloading on-device AI... $progress%';
        notifyListeners();
      }).install();

      _hasActiveModel = true;
      _activeModelLabel =
          modelType == ModelType.qwen ? 'LiteRT-LM On-Device' : 'Gemma 4B (LiteRT-LM)';
      _activeModel = null;
      _downloadProgress = 100;
      _statusMessage = 'On-device Edge AI ready ($_activeModelLabel)';
    } catch (e) {
      _statusMessage = 'Download failed: $e';
      rethrow;
    } finally {
      _isInstalling = false;
      notifyListeners();
    }
  }

  Future<InferenceModel> _ensureModel({
    bool supportImage = false,
    bool supportAudio = false,
  }) async {
    if (_activeModel != null && !supportImage && !supportAudio) {
      return _activeModel!;
    }
    final model = await FlutterGemma.getActiveModel(
      maxTokens: 1024,
      preferredBackend: PreferredBackend.gpu,
      supportImage: supportImage,
      supportAudio: supportAudio,
      maxNumImages: supportImage ? 1 : null,
    );
    if (!supportImage && !supportAudio) {
      _activeModel = model;
    }
    return model;
  }

  Future<String> generateLocal({
    required String prompt,
    Uint8List? imageBytes,
    Uint8List? audioBytes,
  }) async {
    if (!_hasActiveModel) {
      throw StateError('No on-device Gemma 4B model installed.');
    }
    final model = await _ensureModel(
      supportImage: imageBytes != null,
      supportAudio: audioBytes != null,
    );
    final session = await model.createSession();
    try {
      if (imageBytes != null) {
        await session.addQueryChunk(
          Message.withImage(
            text: prompt,
            imageBytes: imageBytes,
            isUser: true,
          ),
        );
      } else if (audioBytes != null) {
        await session.addQueryChunk(
          Message.withAudio(
            text: prompt,
            audioBytes: audioBytes,
            isUser: true,
          ),
        );
      } else {
        await session.addQueryChunk(
          Message.text(text: prompt, isUser: true),
        );
      }
      return await session.getResponse();
    } finally {
      await session.close();
    }
  }
}
