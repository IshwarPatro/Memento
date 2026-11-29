import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../data/repositories/memento_repository.dart';
import '../../../data/services/edge_ai_service.dart';
import '../../../data/services/firebase_service.dart';
import '../../../domain/models/memento_models.dart';
import '../../core/badges.dart';
import '../../core/pixel_widgets.dart';
import '../../core/theme.dart';

class HybridAILabScreen extends StatefulWidget {
  const HybridAILabScreen({super.key, required this.repository});

  final MementoRepository repository;

  @override
  State<HybridAILabScreen> createState() => _HybridAILabScreenState();
}

class _HybridAILabScreenState extends State<HybridAILabScreen> {
  final _noteCtrl = TextEditingController();

  bool _running = false;
  StructuredNoteAnalysis? _result;
  InferenceSource _source = InferenceSource.none;
  String? _modelUsed;
  int? _latencyMs;
  String? _error;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickLocalModelFile() async {
    try {
      final picked = await FilePicker.pickFiles(type: FileType.any);
      final path = picked?.files.single.path;
      if (path == null) return;
      await EdgeAIService.instance.installFromLocalFile(path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Local model error: $e')),
        );
      }
    }
  }

  Future<void> _oneTapDownloadModel() async {
    final url = FirebaseService.instance.edgeModelUrl;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Starting on-device Gemma download...')),
    );
    try {
      await EdgeAIService.instance.installFromNetwork(url: url);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('On-device Gemma model ready!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e')),
        );
      }
    }
  }

  Future<void> _runTest() async {
    if (_noteCtrl.text.trim().isEmpty) return;
    setState(() {
      _running = true;
      _error = null;
    });
    try {
      final res = await widget.repository.ai.organiseNote(
        projectId: 'ai-lab',
        noteText: _noteCtrl.text.trim(),
      );
      setState(() {
        _result = res.data;
        _source = res.inferenceSource;
        _modelUsed = res.modelUsed;
        _latencyMs = res.latencyMs;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final edge = EdgeAIService.instance;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'HYBRID AI LAB',
          style: TextStyle(
            fontFamily: MementoTheme.monoFont,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([widget.repository, edge]),
        builder: (context, _) {
          final jobs = widget.repository.recentJobs;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Clean One-Tap On-Device Model Manager (no token prompts!)
              PixelPanel(
                headerTitle: 'ON-DEVICE // LITERT-LM GEMMA',
                backgroundColor: MementoTheme.sage,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PixelTag(
                      label: edge.isReady
                          ? 'EDGE:READY'
                          : 'EDGE:CLOUD FALLBACK',
                      dotColor: edge.isReady
                          ? MementoTheme.parchment
                          : MementoTheme.leather,
                      backgroundColor: MementoTheme.navy,
                      textColor: MementoTheme.parchment,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      edge.statusMessage,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: MementoTheme.ink,
                      ),
                    ),
                    if (edge.isInstalling || edge.isPaused) ...[
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: edge.downloadProgress > 0
                            ? edge.downloadProgress / 100.0
                            : (edge.isPaused ? 0.0 : null),
                        backgroundColor: MementoTheme.parchment,
                        color: edge.isPaused
                            ? MementoTheme.navy
                            : MementoTheme.leather,
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (edge.isInstalling)
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: edge.pauseDownload,
                              icon: const Icon(Icons.pause, size: 16),
                              label: Text('PAUSE (${edge.downloadProgress}%)'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: edge.cancelDownload,
                            icon: const Icon(Icons.close, size: 16),
                            label: const Text('CANCEL'),
                          ),
                        ],
                      )
                    else if (edge.isPaused)
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _oneTapDownloadModel,
                              icon: const Icon(Icons.play_arrow, size: 16),
                              label: Text('RESUME (${edge.downloadProgress}%)'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: edge.cancelDownload,
                            icon: const Icon(Icons.close, size: 16),
                            label: const Text('CANCEL'),
                          ),
                        ],
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _oneTapDownloadModel,
                          icon: const Icon(Icons.download, size: 16),
                          label: const Text('DOWNLOAD OFFLINE AI'),
                        ),
                      ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed:
                            edge.isInstalling ? null : _pickLocalModelFile,
                        icon: const Icon(Icons.folder_open, size: 16),
                        label: const Text('LOAD LOCAL .LITERTLM / .TASK FILE'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Live Hybrid Test Bench
              PixelPanel(
                headerTitle: 'TEST // HYBRID ROUTER',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _noteCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Enter a field observation to test...',
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _running ? null : _runTest,
                        icon: _running
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: MementoTheme.parchment),
                              )
                            : const Icon(Icons.auto_awesome, size: 17),
                        label: Text(
                          _running
                              ? 'RUNNING HYBRID AI...'
                              : 'RUN HYBRID ANALYSIS',
                        ),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _error!,
                        style: const TextStyle(
                            fontSize: 12, color: MementoTheme.rose),
                      ),
                    ],
                  ],
                ),
              ),
              if (_result != null) ...[
                const SizedBox(height: 14),
                PixelPanel(
                  headerTitle: 'OUTPUT // ${_latencyMs ?? 0}MS',
                  headerTrailing: InferenceBadge(
                    source: _source,
                    modelUsed: _modelUsed,
                    compact: true,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _result!.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: MementoTheme.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _result!.summary,
                        style: const TextStyle(fontSize: 13, height: 1.4),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _result!.tags
                            .map((t) => PixelTag(label: '#$t'))
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Text(
                'AI TELEMETRY (${jobs.length})',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.9,
                  color: MementoTheme.navy,
                ),
              ),
              const SizedBox(height: 8),
              for (final job in jobs)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(job.task,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    '${job.status} · ${job.latencyMs ?? 0}ms',
                    style: const TextStyle(
                      fontSize: 11,
                      color: MementoTheme.textMuted,
                    ),
                  ),
                  trailing: InferenceBadge(
                    source: job.inferenceSource,
                    modelUsed: job.modelUsed,
                    compact: true,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
