import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_gemma/flutter_gemma.dart';
import 'package:path_provider/path_provider.dart';

/// On-device Edge AI service powered by LiteRT-LM (`flutter_gemma`).
/// Supports resumable Pause/Resume/Cancel HTTP downloads, local file loading,
/// and crash-safe CPU inference on Android devices & emulators.
class EdgeAIService extends ChangeNotifier {
  EdgeAIService._();
  static final EdgeAIService instance = EdgeAIService._();

  bool _initialized = false;
  bool _hasActiveModel = false;
  bool _isInstalling = false;
  bool _isPaused = false;
  bool _pauseRequested = false;
  bool _cancelRequested = false;
  int _downloadProgress = 0;
  int _downloadedBytes = 0;
  int _totalBytes = 0;
  String? _activeDownloadUrl;
  String? _partialFilePath;
  HttpClient? _httpClient;
  String _statusMessage = 'Offline AI not installed (using Cloud fallback)';
  String? _activeModelLabel;
  InferenceModel? _activeModel;

  bool get isReady => _hasActiveModel;
  bool get isInstalling => _isInstalling;
  bool get isPaused => _isPaused;
  bool get hasPartialDownload => _isPaused && _downloadedBytes > 0;
  int get downloadProgress => _downloadProgress;
  int get downloadedBytes => _downloadedBytes;
  int get totalBytes => _totalBytes;
  String get statusMessage => _statusMessage;
  String get activeModelLabel => _activeModelLabel ?? 'LiteRT-LM On-Device';

  /// Only multimodal Gemma 3n / Gemma 4B bundles support native vision/audio.
  /// Text-only Qwen2.5 `.task` bundles must NOT be invoked with image/audio
  /// sessions or MediaPipe native code will abort.
  bool get supportsVision {
    final label = (_activeModelLabel ?? '').toLowerCase();
    return _hasActiveModel &&
        (label.contains('gemma-3n') ||
            label.contains('gemma3n') ||
            label.contains('gemma-4') ||
            label.contains('multimodal'));
  }

  bool get supportsAudio => supportsVision;

  String get downloadedSizeLabel {
    final dlMb = (_downloadedBytes / (1024 * 1024)).toStringAsFixed(1);
    if (_totalBytes > 0) {
      final totMb = (_totalBytes / (1024 * 1024)).toStringAsFixed(1);
      return '$dlMb / $totMb MB';
    }
    return '$dlMb MB';
  }

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await FlutterGemma.initialize();
      _initialized = true;
      _hasActiveModel = FlutterGemma.hasActiveModel();
      if (_hasActiveModel) {
        _statusMessage = 'On-device AI ready (LiteRT-LM)';
      }
      await _checkExistingPartial();
      notifyListeners();
    } catch (e) {
      debugPrint('[Memento EdgeAI] init skipped: $e');
    }
  }

  Future<void> _checkExistingPartial() async {
    if (kIsWeb) return;
    try {
      final dir = await getApplicationSupportDirectory();
      final modelDir = Directory('${dir.path}/memento_models');
      if (!modelDir.existsSync()) return;
      for (final entity in modelDir.listSync()) {
        if (entity is File && entity.path.endsWith('.part')) {
          final len = entity.lengthSync();
          if (len > 0) {
            _partialFilePath = entity.path;
            _downloadedBytes = len;
            _isPaused = true;
            _statusMessage = 'Download paused ($downloadedSizeLabel) — tap Resume';
          }
          break;
        }
      }
    } catch (_) {}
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
    _isPaused = false;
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

  void pauseDownload() {
    if (!_isInstalling) return;
    _pauseRequested = true;
    _isPaused = true;
    _statusMessage = 'Paused at $_downloadProgress% ($downloadedSizeLabel)';
    _httpClient?.close(force: true);
    _httpClient = null;
    notifyListeners();
  }

  Future<void> cancelDownload() async {
    _cancelRequested = true;
    _pauseRequested = false;
    _isInstalling = false;
    _isPaused = false;
    _httpClient?.close(force: true);
    _httpClient = null;
    if (_partialFilePath != null && !kIsWeb) {
      try {
        final f = File(_partialFilePath!);
        if (f.existsSync()) await f.delete();
      } catch (_) {}
    }
    _partialFilePath = null;
    _downloadedBytes = 0;
    _totalBytes = 0;
    _downloadProgress = 0;
    _statusMessage = 'Download cancelled';
    notifyListeners();
  }

  Future<void> resumeDownload({required String fallbackUrl}) async {
    final url = _activeDownloadUrl ?? fallbackUrl;
    await installFromNetwork(url: url);
  }

  Future<void> installFromNetwork({
    required String url,
    String? huggingFaceToken,
  }) async {
    await initialize();
    if (_isInstalling) return;

    _activeDownloadUrl = url;
    _isInstalling = true;
    _isPaused = false;
    _pauseRequested = false;
    _cancelRequested = false;
    notifyListeners();

    if (kIsWeb) {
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
            modelType == ModelType.qwen ? 'Qwen2.5 0.5B (LiteRT-LM)' : 'Gemma (LiteRT-LM)';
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
      return;
    }

    IOSink? sink;
    try {
      final dir = await getApplicationSupportDirectory();
      final modelDir = Directory('${dir.path}/memento_models');
      if (!modelDir.existsSync()) {
        modelDir.createSync(recursive: true);
      }

      final uri = Uri.parse(url);
      final fileName = uri.pathSegments.isNotEmpty
          ? uri.pathSegments.last
          : 'memento_edge_model.task';
      final finalPath = '${modelDir.path}/$fileName';
      final partPath = '$finalPath.part';
      _partialFilePath = partPath;

      final partFile = File(partPath);
      var existingBytes = partFile.existsSync() ? partFile.lengthSync() : 0;
      _downloadedBytes = existingBytes;
      _statusMessage = existingBytes > 0
          ? 'Resuming download ($downloadedSizeLabel)...'
          : 'Connecting to model server...';
      notifyListeners();

      final client = HttpClient();
      _httpClient = client;

      final request = await client.getUrl(uri);
      if (huggingFaceToken != null && huggingFaceToken.isNotEmpty) {
        request.headers.set('Authorization', 'Bearer $huggingFaceToken');
      }
      if (existingBytes > 0) {
        request.headers.set('Range', 'bytes=$existingBytes-');
      }

      final response = await request.close();

      if (response.statusCode == 206) {
        // Resuming from existingBytes
        final remaining = response.contentLength;
        _totalBytes = remaining > 0 ? existingBytes + remaining : 0;
        sink = partFile.openWrite(mode: FileMode.append);
      } else if (response.statusCode >= 200 && response.statusCode < 300) {
        // Server sent full file from byte 0
        existingBytes = 0;
        _downloadedBytes = 0;
        _totalBytes = response.contentLength > 0 ? response.contentLength : 0;
        sink = partFile.openWrite(mode: FileMode.write);
      } else {
        throw HttpException(
          'Model server returned HTTP ${response.statusCode}',
          uri: uri,
        );
      }

      var lastUiUpdate = DateTime.now();
      await for (final chunk in response) {
        if (_pauseRequested || _cancelRequested) {
          break;
        }
        sink.add(chunk);
        _downloadedBytes += chunk.length;
        if (_totalBytes > 0) {
          _downloadProgress =
              ((_downloadedBytes / _totalBytes) * 100).clamp(0, 99).round();
        }
        final now = DateTime.now();
        if (now.difference(lastUiUpdate).inMilliseconds >= 250) {
          lastUiUpdate = now;
          _statusMessage =
              'Downloading... $_downloadProgress% ($downloadedSizeLabel)';
          notifyListeners();
        }
      }

      await sink.flush();
      await sink.close();
      sink = null;
      client.close();
      _httpClient = null;

      if (_cancelRequested) {
        return;
      }

      if (_pauseRequested) {
        _isPaused = true;
        _statusMessage = 'Paused at $_downloadProgress% ($downloadedSizeLabel)';
        return;
      }

      // Download complete — move .part -> finalPath and register in FlutterGemma
      final finalFile = File(finalPath);
      if (finalFile.existsSync()) {
        await finalFile.delete();
      }
      await partFile.rename(finalPath);
      _partialFilePath = null;

      _statusMessage = 'Installing on-device model...';
      notifyListeners();

      final isBinary = fileName.toLowerCase().endsWith('.bin');
      final modelType = _detectModelType(fileName);
      await FlutterGemma.installModel(
        modelType: modelType,
        fileType: isBinary ? ModelFileType.binary : ModelFileType.task,
      ).fromFile(finalPath).install();

      _hasActiveModel = true;
      _isPaused = false;
      _activeModelLabel =
          modelType == ModelType.qwen ? 'Qwen2.5 0.5B (LiteRT-LM)' : fileName;
      _activeModel = null;
      _downloadProgress = 100;
      _statusMessage = 'On-device AI ready ($_activeModelLabel)';
    } catch (e) {
      if (_pauseRequested) {
        _isPaused = true;
        _statusMessage = 'Paused at $_downloadProgress% ($downloadedSizeLabel)';
        return;
      }
      if (_cancelRequested) {
        return;
      }
      _statusMessage = 'Download failed: $e';
      rethrow;
    } finally {
      try {
        await sink?.close();
      } catch (_) {}
      _httpClient = null;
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
    // Use CPU backend for broad stability across Android phones & emulators
    // (OpenCL/Vulkan GPU delegates can trigger native SIGSEGV on some devices).
    final model = await FlutterGemma.getActiveModel(
      maxTokens: 1024,
      preferredBackend: PreferredBackend.cpu,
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
      throw StateError('No on-device LiteRT-LM model installed.');
    }
    if (imageBytes != null && !supportsVision) {
      throw UnsupportedError('Installed local model is text-only.');
    }
    if (audioBytes != null && !supportsAudio) {
      throw UnsupportedError('Installed local model is text-only.');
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
