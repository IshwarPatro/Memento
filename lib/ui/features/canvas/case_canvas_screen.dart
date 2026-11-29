import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

import '../../../data/repositories/memento_repository.dart';
import '../../../domain/models/memento_models.dart';
import '../../core/badges.dart';
import '../../core/pixel_widgets.dart';
import '../../core/theme.dart';
import 'audio_player_drawer.dart';
import 'canvas_painters.dart';

class CaseCanvasScreen extends StatefulWidget {
  const CaseCanvasScreen({
    super.key,
    required this.repository,
    required this.projectId,
  });

  final MementoRepository repository;
  final String projectId;

  @override
  State<CaseCanvasScreen> createState() => _CaseCanvasScreenState();
}

class _CaseCanvasScreenState extends State<CaseCanvasScreen> {
  static const double _canvasSize = 2000;
  static const double _cardWidth = 236;

  final _picker = ImagePicker();
  final _audioRecorder = AudioRecorder();
  final _transformController = TransformationController();
  final _uuid = const Uuid();
  final Map<String, Uint8List> _memoryImages = {};
  final Map<String, Uint8List> _memoryAudio = {};
  final Map<String, Offset> _dragPositions = {};
  final List<ResearchMessage> _boardChat = [];

  String? _selectedEntryId;
  bool _pinMode = false;
  String? _pinSourceId;
  String? _busyEntryId;
  bool _boardBusy = false;
  bool _showEmptyHint = true;

  @override
  void dispose() {
    _audioRecorder.dispose();
    _transformController.dispose();
    super.dispose();
  }

  void _zoomBy(double factor) {
    final currentScale = _transformController.value.getMaxScaleOnAxis();
    final nextScale = (currentScale * factor).clamp(0.22, 1.8);
    final ratio = nextScale / currentScale;
    final current = _transformController.value.clone();
    current.scaleByDouble(ratio, ratio, 1.0, 1.0);
    setState(() {
      _transformController.value = current;
    });
  }

  void _fitFullBoard(List<FieldEntry> entries) {
    if (entries.isEmpty) {
      setState(() => _transformController.value = Matrix4.identity());
      return;
    }
    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = 0;
    double maxY = 0;
    for (final e in entries) {
      if (e.posX < minX) minX = e.posX;
      if (e.posY < minY) minY = e.posY;
      if (e.posX + _cardWidth > maxX) maxX = e.posX + _cardWidth;
      if (e.posY + 280 > maxY) maxY = e.posY + 280;
    }

    final size = MediaQuery.of(context).size;
    final viewW = size.width - 24;
    final viewH = size.height - 220;
    final contentW = (maxX - minX + 48).clamp(260.0, _canvasSize);
    final contentH = (maxY - minY + 48).clamp(260.0, _canvasSize);
    final scale = (viewW / contentW < viewH / contentH
            ? viewW / contentW
            : viewH / contentH)
        .clamp(0.22, 1.0);

    final tx = 12.0 - (minX - 24.0) * scale;
    final ty = 12.0 - (minY - 24.0) * scale;

    final m = Matrix4.identity()
      ..translateByDouble(tx, ty, 0.0, 1.0)
      ..scaleByDouble(scale, scale, 1.0, 1.0);
    setState(() {
      _transformController.value = m;
    });
  }

  Offset _nextSpawnPosition(List<FieldEntry> entries) {
    final idx = entries.length;
    final col = idx % 2;
    final row = idx ~/ 2;
    return Offset(28.0 + col * 260.0, 28.0 + row * 250.0);
  }

  Future<void> _addStickyNote() async {
    final entries = widget.repository.entriesForProject(widget.projectId);
    final pos = _nextSpawnPosition(entries);
    final now = DateTime.now();
    final entry = FieldEntry(
      id: 'entry-${_uuid.v4().substring(0, 8)}',
      projectId: widget.projectId,
      ownerId: widget.repository.userId,
      type: EntryType.text,
      title: 'Note #${entries.length + 1}',
      content: '',
      capturedAt: now,
      createdAt: now,
      updatedAt: now,
      evidenceStatus: EvidenceStatus.recorded,
      uploadStatus: UploadStatus.pending,
      posX: pos.dx,
      posY: pos.dy,
      orderIndex: entries.length,
      cardTint: entries.length.isEven ? 'paper' : 'sage',
    );
    await widget.repository.saveEntry(entry);
    setState(() => _selectedEntryId = entry.id);
    if (mounted) {
      await _openEditCardSheet(entry);
    }
  }

  Future<void> _addPhotoCard(ImageSource source) async {
    final file = await _picker.pickImage(source: source, imageQuality: 85);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final entries = widget.repository.entriesForProject(widget.projectId);
    final pos = _nextSpawnPosition(entries);
    final now = DateTime.now();
    final id = 'entry-${_uuid.v4().substring(0, 8)}';
    _memoryImages[id] = bytes;

    final entry = FieldEntry(
      id: id,
      projectId: widget.projectId,
      ownerId: widget.repository.userId,
      type: EntryType.image,
      title: 'Photo #${entries.length + 1}',
      content: 'Captured field photograph.',
      localMediaPath: kIsWeb ? null : file.path,
      mediaMimeType: 'image/jpeg',
      capturedAt: now,
      createdAt: now,
      updatedAt: now,
      evidenceStatus: EvidenceStatus.recorded,
      uploadStatus: UploadStatus.pending,
      posX: pos.dx,
      posY: pos.dy,
      orderIndex: entries.length,
      cardTint: 'paper',
    );
    await widget.repository.saveEntry(
      entry,
      mediaBytes: bytes,
      fileName: file.name,
    );
    setState(() => _selectedEntryId = entry.id);
  }

  Future<void> _openAudioRecorderSheet() async {
    bool isRecording = false;
    String? recordedPath;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: MementoTheme.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: MementoTheme.ink, width: 2),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'FIELD AUDIO RECORDER',
                  style: TextStyle(
                    fontFamily: MementoTheme.monoFont,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: MementoTheme.navy,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isRecording
                      ? '● RECORDING MICROPHONE...'
                      : 'Tap record to capture voice memo or interview onto the canvas.',
                  style: TextStyle(
                    fontFamily: MementoTheme.monoFont,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isRecording ? MementoTheme.rose : MementoTheme.ink,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () async {
                    if (!isRecording) {
                      final hasPerm = await _audioRecorder.hasPermission();
                      if (!hasPerm) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                              content: Text('Microphone permission denied.'),
                            ),
                          );
                        }
                        return;
                      }
                      final dir = await getTemporaryDirectory();
                      final path =
                          '${dir.path}/memento_${DateTime.now().millisecondsSinceEpoch}.m4a';
                      await _audioRecorder.start(
                        const RecordConfig(encoder: AudioEncoder.aacLc),
                        path: path,
                      );
                      setLocal(() {
                        isRecording = true;
                        recordedPath = path;
                      });
                    } else {
                      final path = await _audioRecorder.stop();
                      setLocal(() {
                        isRecording = false;
                        recordedPath = path ?? recordedPath;
                      });
                      if (recordedPath != null && ctx.mounted) {
                        Navigator.pop(ctx);
                      }
                    }
                  },
                  icon: Icon(isRecording ? Icons.stop : Icons.mic, size: 18),
                  label: Text(
                    isRecording ? 'STOP & PIN TO CANVAS' : 'START RECORDING',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (recordedPath != null) {
      final entries = widget.repository.entriesForProject(widget.projectId);
      final pos = _nextSpawnPosition(entries);
      final now = DateTime.now();
      final id = 'entry-${_uuid.v4().substring(0, 8)}';
      Uint8List? audioBytes;
      if (!kIsWeb && File(recordedPath!).existsSync()) {
        audioBytes = await File(recordedPath!).readAsBytes();
        _memoryAudio[id] = audioBytes;
      }

      final entry = FieldEntry(
        id: id,
        projectId: widget.projectId,
        ownerId: widget.repository.userId,
        type: EntryType.audio,
        title: 'Audio Tape #${entries.length + 1}',
        content: 'Recorded field audio clip.',
        localMediaPath: recordedPath,
        mediaMimeType: 'audio/mp4',
        capturedAt: now,
        createdAt: now,
        updatedAt: now,
        evidenceStatus: EvidenceStatus.recorded,
        uploadStatus: UploadStatus.pending,
        posX: pos.dx,
        posY: pos.dy,
        orderIndex: entries.length,
        cardTint: 'sage',
      );
      await widget.repository.saveEntry(
        entry,
        mediaBytes: audioBytes,
        fileName: '$id.m4a',
      );
      setState(() => _selectedEntryId = entry.id);
    }
  }

  Future<void> _snapCardsToOrder() async {
    final entries =
        List<FieldEntry>.from(widget.repository.entriesForProject(widget.projectId))
          ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    for (var i = 0; i < entries.length; i++) {
      final col = i % 2;
      final row = i ~/ 2;
      await widget.repository.saveEntry(
        entries[i].copyWith(
          posX: 28.0 + col * 260.0,
          posY: 28.0 + row * 260.0,
          orderIndex: i,
          updatedAt: DateTime.now(),
        ),
      );
    }
  }

  Future<void> _handlePinTap(FieldEntry entry) async {
    if (!_pinMode) {
      setState(() {
        _pinMode = true;
        _pinSourceId = entry.id;
        _selectedEntryId = entry.id;
      });
      return;
    }

    if (_pinSourceId == null) {
      setState(() => _pinSourceId = entry.id);
      return;
    }

    if (_pinSourceId == entry.id) {
      setState(() {
        _pinMode = false;
        _pinSourceId = null;
      });
      return;
    }

    final srcId = _pinSourceId!;
    final tgtId = entry.id;
    setState(() {
      _pinMode = false;
      _pinSourceId = null;
    });

    await _showCreatePinLinkDialog(srcId, tgtId);
  }

  Future<void> _showCreatePinLinkDialog(String srcId, String tgtId) async {
    var rel = ConnectionType.supports;
    final rationaleCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.05,
        child: StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            titlePadding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
            contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            title: Row(
              children: [
                const Expanded(
                  child: Text(
                    'CONNECT PINS',
                    style: TextStyle(
                      fontFamily: MementoTheme.monoFont,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: MementoTheme.navy,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => Navigator.pop(ctx, false),
                  child: const Icon(Icons.close, size: 18, color: MementoTheme.ink),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 4),
                  DropdownButtonFormField<ConnectionType>(
                    initialValue: rel,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'RELATIONSHIP'),
                    items: ConnectionType.values
                        .map((r) => DropdownMenuItem(
                              value: r,
                              child: Text(
                                EvidenceConnection.relationshipToWire(r)
                                    .replaceAll('_', ' ')
                                    .toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (v) => setLocal(() => rel = v ?? rel),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: rationaleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'NOTE (OPTIONAL)',
                      hintText: 'Why are these cards pinned together?',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('[CANCEL]'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('PIN THREAD'),
              ),
            ],
          ),
        ),
      ),
    );

    if (ok == true) {
      await widget.repository.saveConnection(
        EvidenceConnection(
          id: 'conn-${_uuid.v4().substring(0, 8)}',
          projectId: widget.projectId,
          ownerId: widget.repository.userId,
          sourceEntryId: srcId,
          targetEntryId: tgtId,
          relationship: rel,
          rationale: rationaleCtrl.text.trim().isEmpty
              ? 'Pinned by researcher on canvas.'
              : rationaleCtrl.text.trim(),
          status: 'approved',
          createdBy: 'user',
          createdAt: DateTime.now(),
        ),
      );
    }
  }

  Future<void> _improveCardText(FieldEntry entry) async {
    if (entry.content.trim().isEmpty) return;
    setState(() => _busyEntryId = entry.id);
    try {
      final res = await widget.repository.ai.improveText(
        projectId: widget.projectId,
        text: entry.content,
      );
      await widget.repository.saveEntry(
        entry.copyWith(
          content: res.data,
          aiInferenceSource: res.inferenceSource,
          aiModelUsed: res.modelUsed,
          updatedAt: DateTime.now(),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('AI error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busyEntryId = null);
    }
  }

  Future<void> _categoriseCard(FieldEntry entry) async {
    setState(() => _busyEntryId = entry.id);
    try {
      if (entry.type == EntryType.image) {
        Uint8List? bytes = _memoryImages[entry.id];
        if (bytes == null &&
            !kIsWeb &&
            entry.localMediaPath != null &&
            File(entry.localMediaPath!).existsSync()) {
          bytes = await File(entry.localMediaPath!).readAsBytes();
        }
        if (bytes != null) {
          final res = await widget.repository.ai.describeImage(
            projectId: widget.projectId,
            imageBytes: bytes,
            mimeType: entry.mediaMimeType ?? 'image/jpeg',
            contextNote: entry.content,
          );
          await widget.repository.saveEntry(
            entry.copyWith(
              title: res.data.title,
              aiSummary: res.data.summary,
              category: res.data.category,
              tags: {...entry.tags, ...res.data.tags}.toList(),
              aiNeedsVerification: res.data.needsVerification,
              aiStatus: 'completed',
              aiInferenceSource: res.inferenceSource,
              aiModelUsed: res.modelUsed,
              updatedAt: DateTime.now(),
            ),
          );
          return;
        }
      }

      if (entry.type == EntryType.audio || entry.type == EntryType.voiceNote) {
        Uint8List? bytes = _memoryAudio[entry.id];
        if (bytes == null &&
            !kIsWeb &&
            entry.localMediaPath != null &&
            File(entry.localMediaPath!).existsSync()) {
          bytes = await File(entry.localMediaPath!).readAsBytes();
        }
        if (bytes != null) {
          final res = await widget.repository.ai.analyseAudio(
            projectId: widget.projectId,
            audioBytes: bytes,
            mimeType: entry.mediaMimeType ?? 'audio/mp4',
            contextNote: entry.content,
          );
          await widget.repository.saveEntry(
            entry.copyWith(
              title: res.data.title,
              aiSummary: res.data.summary,
              category: res.data.category,
              tags: {...entry.tags, ...res.data.tags}.toList(),
              aiNeedsVerification: res.data.needsVerification,
              aiStatus: 'completed',
              aiInferenceSource: res.inferenceSource,
              aiModelUsed: res.modelUsed,
              updatedAt: DateTime.now(),
            ),
          );
          return;
        }
      }

      final res = await widget.repository.ai.organiseNote(
        projectId: widget.projectId,
        noteText: '${entry.title}\n${entry.content}',
      );
      await widget.repository.saveEntry(
        entry.copyWith(
          title: res.data.title,
          aiSummary: res.data.summary,
          category: res.data.category,
          tags: {...entry.tags, ...res.data.tags}.toList(),
          aiNeedsVerification: res.data.needsVerification,
          aiStatus: 'completed',
          aiInferenceSource: res.inferenceSource,
          aiModelUsed: res.modelUsed,
          updatedAt: DateTime.now(),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('AI error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busyEntryId = null);
    }
  }

  Future<void> _cycleStatus(FieldEntry entry) async {
    const order = [
      EvidenceStatus.recorded,
      EvidenceStatus.verified,
      EvidenceStatus.aiInterpretation,
    ];
    final next = order[(order.indexOf(entry.evidenceStatus) + 1) % order.length];
    await widget.repository.saveEntry(
      entry.copyWith(evidenceStatus: next, updatedAt: DateTime.now()),
    );
  }

  Future<void> _openEditCardSheet(FieldEntry entry) async {
    final titleCtrl = TextEditingController(text: entry.title);
    final contentCtrl = TextEditingController(text: entry.content);
    final orderCtrl = TextEditingController(text: '${entry.orderIndex + 1}');
    var tint = entry.cardTint;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MementoTheme.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: MementoTheme.ink, width: 2),
      ),
      builder: (ctx) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.05,
        child: StatefulBuilder(
          builder: (ctx, setLocal) => Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              14,
              16,
              MediaQuery.of(ctx).viewInsets.bottom + 14,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'EDIT STICKY CARD',
                          style: TextStyle(
                            fontFamily: MementoTheme.monoFont,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: MementoTheme.navy,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => Navigator.pop(ctx, false),
                        child: const Icon(Icons.close,
                            size: 18, color: MementoTheme.ink),
                      ),
                    ],
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'TITLE'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: contentCtrl,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'OBSERVATION / NOTE',
                    hintText: 'Write freely anywhere on your case board...',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: TextField(
                        controller: orderCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'ORDER #'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'paper', label: Text('Cream')),
                          ButtonSegment(value: 'sage', label: Text('Sage')),
                        ],
                        selected: {tint},
                        onSelectionChanged: (s) =>
                            setLocal(() => tint = s.first),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('SAVE CARD'),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );

    if (saved == true) {
      final parsedOrder = (int.tryParse(orderCtrl.text.trim()) ?? 1) - 1;
      await widget.repository.saveEntry(
        entry.copyWith(
          title: titleCtrl.text.trim().isEmpty
              ? entry.title
              : titleCtrl.text.trim(),
          content: contentCtrl.text.trim(),
          orderIndex: parsedOrder < 0 ? 0 : parsedOrder,
          cardTint: tint,
          updatedAt: DateTime.now(),
        ),
      );
    }
  }

  Future<void> _openBoardAISheet(
    Project project,
    List<FieldEntry> entries,
    List<EvidenceConnection> connections,
  ) async {
    final askCtrl = TextEditingController();
    final sketchCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MementoTheme.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: MementoTheme.ink, width: 2),
      ),
      builder: (ctx) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.05,
        child: StatefulBuilder(
          builder: (ctx, setLocal) => SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                14,
                16,
                MediaQuery.of(ctx).viewInsets.bottom + 14,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'BOARD AI ACTIONS',
                            style: TextStyle(
                              fontFamily: MementoTheme.monoFont,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: MementoTheme.navy,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.pop(ctx),
                          child: const Icon(Icons.close,
                              size: 18, color: MementoTheme.ink),
                        ),
                      ],
                    ),
                  const SizedBox(height: 12),

                  // 1. Auto-Connect Pins & Story Export
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: _boardBusy || entries.length < 2
                            ? null
                            : () async {
                                setLocal(() => _boardBusy = true);
                                try {
                                  final res = await widget.repository.ai
                                      .suggestConnections(
                                    projectId: project.id,
                                    ownerId: widget.repository.userId,
                                    entries: entries,
                                    existing: connections,
                                  );
                                  for (final c in res.data) {
                                    await widget.repository.saveConnection(c);
                                  }
                                  if (ctx.mounted) Navigator.pop(ctx);
                                } catch (e) {
                                  if (ctx.mounted) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      SnackBar(content: Text('AI error: $e')),
                                    );
                                  }
                                } finally {
                                  setLocal(() => _boardBusy = false);
                                }
                              },
                        icon: const Icon(Icons.push_pin_outlined, size: 15),
                        label: const Text('AUTO-CONNECT PINS'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _boardBusy || entries.isEmpty
                            ? null
                            : () async {
                                setLocal(() => _boardBusy = true);
                                try {
                                  final res = await widget.repository.ai
                                      .generateStoryOutline(
                                    project: project,
                                    ownerId: widget.repository.userId,
                                    entries: entries,
                                    connections: connections,
                                    format: StoryFormat.documentaryOutline,
                                  );
                                  await widget.repository.saveStory(res.data);
                                  final md = StringBuffer()
                                    ..writeln('# ${res.data.title}\n');
                                  for (final s in res.data.sections) {
                                    md.writeln('## ${s.heading}\n${s.content}\n');
                                  }
                                  await Clipboard.setData(
                                      ClipboardData(text: md.toString()));
                                  if (ctx.mounted) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Story Dossier copied to clipboard!'),
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (ctx.mounted) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      SnackBar(content: Text('AI error: $e')),
                                    );
                                  }
                                } finally {
                                  setLocal(() => _boardBusy = false);
                                }
                              },
                        icon: const Icon(Icons.menu_book_outlined, size: 15),
                        label: const Text('COPY STORY .MD'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // 2. Generate Scene Sketch onto Canvas
                  TextField(
                    controller: sketchCtrl,
                    decoration: const InputDecoration(
                      labelText: 'GENERATE FIELD SKETCH (CLOUD AI)',
                      hintText: 'e.g., abandoned stone corridor with broken windows',
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _boardBusy
                        ? null
                        : () async {
                            final prompt = sketchCtrl.text.trim();
                            if (prompt.isEmpty) return;
                            setLocal(() => _boardBusy = true);
                            try {
                              final res = await widget.repository.ai
                                  .generateSceneSketch(
                                projectId: project.id,
                                prompt: prompt,
                              );
                              final pos = _nextSpawnPosition(entries);
                              final now = DateTime.now();
                              final id = 'entry-${_uuid.v4().substring(0, 8)}';
                              _memoryImages[id] = res.data;
                              final card = FieldEntry(
                                id: id,
                                projectId: project.id,
                                ownerId: widget.repository.userId,
                                type: EntryType.image,
                                title: 'AI Sketch: $prompt',
                                content: 'Generated field visual reference.',
                                mediaMimeType: 'image/png',
                                capturedAt: now,
                                createdAt: now,
                                updatedAt: now,
                                evidenceStatus: EvidenceStatus.aiInterpretation,
                                uploadStatus: UploadStatus.pending,
                                aiInferenceSource: res.inferenceSource,
                                aiModelUsed: res.modelUsed,
                                posX: pos.dx,
                                posY: pos.dy,
                                orderIndex: entries.length,
                              );
                              await widget.repository.saveEntry(
                                card,
                                mediaBytes: res.data,
                                fileName: '$id.png',
                              );
                              if (ctx.mounted) Navigator.pop(ctx);
                            } catch (e) {
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(content: Text('Sketch error: $e')),
                                );
                              }
                            } finally {
                              setLocal(() => _boardBusy = false);
                            }
                          },
                    icon: const Icon(Icons.brush_outlined, size: 15),
                    label: const Text('PIN GENERATED SKETCH TO BOARD'),
                  ),
                  const SizedBox(height: 14),

                  // 3. Inline Ask Board
                  TextField(
                    controller: askCtrl,
                    decoration: const InputDecoration(
                      labelText: 'ASK THIS CASE BOARD',
                      hintText: 'Find contradictions, gaps, or summarise...',
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _boardBusy
                        ? null
                        : () async {
                            final q = askCtrl.text.trim();
                            if (q.isEmpty) return;
                            setLocal(() => _boardBusy = true);
                            try {
                              final res = await widget.repository.ai
                                  .askResearchAssistant(
                                project: project,
                                question: q,
                                entries: entries,
                                connections: connections,
                                history: _boardChat,
                              );
                              _boardChat.add(ResearchMessage(
                                id: 'q-${_uuid.v4().substring(0, 6)}',
                                isUser: true,
                                content: q,
                                createdAt: DateTime.now(),
                              ));
                              _boardChat.add(ResearchMessage(
                                id: 'a-${_uuid.v4().substring(0, 6)}',
                                isUser: false,
                                content: res.data.answer,
                                citedEntryIds: res.data.citedIds,
                                inferenceSource: res.inferenceSource,
                                modelUsed: res.modelUsed,
                                createdAt: DateTime.now(),
                              ));
                              askCtrl.clear();
                              setLocal(() {});
                            } catch (e) {
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(content: Text('AI error: $e')),
                                );
                              }
                            } finally {
                              setLocal(() => _boardBusy = false);
                            }
                          },
                    icon: const Icon(Icons.auto_awesome, size: 15),
                    label: Text(_boardBusy ? 'THINKING...' : 'ASK BOARD'),
                  ),
                  if (_boardChat.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    PixelPanel(
                      headerTitle: 'BOARD ANSWER',
                      backgroundColor: MementoTheme.surface,
                      child: Text(
                        _boardChat.last.content,
                        style: const TextStyle(fontSize: 12, height: 1.45),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildMediaPreview(FieldEntry entry) {
    if (entry.type == EntryType.image) {
      final mem = _memoryImages[entry.id];
      if (mem != null) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            border: Border.all(color: MementoTheme.ink, width: 2),
          ),
          child: Image.memory(mem, height: 110, width: double.infinity, fit: BoxFit.cover),
        );
      }
      if (!kIsWeb &&
          entry.localMediaPath != null &&
          File(entry.localMediaPath!).existsSync()) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            border: Border.all(color: MementoTheme.ink, width: 2),
          ),
          child: Image.file(
            File(entry.localMediaPath!),
            height: 110,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        );
      }
      if (entry.mediaUrl != null) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            border: Border.all(color: MementoTheme.ink, width: 2),
          ),
          child: Image.network(
            entry.mediaUrl!,
            height: 110,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        );
      }
    }

    if (entry.type == EntryType.audio || entry.type == EntryType.voiceNote) {
      return GestureDetector(
        onTap: () => showAudioPlayerDrawer(context, entry),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: MementoTheme.navy,
            border: Border.all(color: MementoTheme.ink, width: 2),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.play_arrow,
                size: 16,
                color: MementoTheme.parchment,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Row(
                  children: List.generate(
                    10,
                    (i) => Expanded(
                      child: Container(
                        height: i.isEven ? 10 : 6,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        color: MementoTheme.parchment,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final project = widget.repository.projectById(widget.projectId);
        if (project == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('CASE FILE')),
            body: const Center(child: Text('Case not found.')),
          );
        }

        final rawEntries = widget.repository.entriesForProject(project.id);
        final entries = rawEntries.map((e) {
          final live = _dragPositions[e.id];
          return live != null ? e.copyWith(posX: live.dx, posY: live.dy) : e;
        }).toList();
        final connections = widget.repository.connectionsForProject(project.id);
        final entriesById = {for (final e in entries) e.id: e};

        return Scaffold(
          appBar: AppBar(
            title: Text(
              project.title.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: MementoTheme.monoFont,
                fontSize: 14,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.9,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Snap cards to chronological order',
                onPressed: _snapCardsToOrder,
                icon: const Icon(Icons.grid_view_sharp),
              ),
            ],
          ),
          body: Stack(
            children: [
              // Infinite Blank Retro-Pixel Canvas
              GestureDetector(
                onTap: () => setState(() {
                  _selectedEntryId = null;
                  if (_pinMode) {
                    _pinMode = false;
                    _pinSourceId = null;
                  }
                }),
                child: InteractiveViewer(
                  transformationController: _transformController,
                  constrained: false,
                  boundaryMargin: const EdgeInsets.all(400),
                  minScale: 0.22,
                  maxScale: 1.8,
                  child: SizedBox(
                    width: _canvasSize,
                    height: _canvasSize,
                    child: Stack(
                      children: [
                        // Subtle pixel dot grid
                        const Positioned.fill(
                          child: CustomPaint(painter: PixelDotGridPainter()),
                        ),

                        // Connector Pin Threads
                        Positioned.fill(
                          child: CustomPaint(
                            painter: ConnectorThreadPainter(
                              entriesById: entriesById,
                              connections: connections,
                              cardWidth: _cardWidth,
                            ),
                          ),
                        ),

                        // Clickable midpoint badges for each pin thread
                        for (final conn in connections)
                          if (entriesById[conn.sourceEntryId] != null &&
                              entriesById[conn.targetEntryId] != null)
                            Builder(builder: (_) {
                              final s = entriesById[conn.sourceEntryId]!;
                              final t = entriesById[conn.targetEntryId]!;
                              final mx = (s.posX + t.posX) / 2 + _cardWidth / 2 - 44;
                              final my = (s.posY + t.posY) / 2;
                              return Positioned(
                                left: mx,
                                top: my,
                                child: GestureDetector(
                                  onTap: () => _openConnectionInspector(conn),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: conn.status == 'approved'
                                          ? MementoTheme.navy
                                          : MementoTheme.leather,
                                      border: Border.all(
                                        color: MementoTheme.ink,
                                        width: 2,
                                      ),
                                    ),
                                    child: Text(
                                      EvidenceConnection.relationshipToWire(
                                        conn.relationship,
                                      ).replaceAll('_', ' ').toUpperCase(),
                                      style: const TextStyle(
                                        fontFamily: MementoTheme.monoFont,
                                        fontSize: 8,
                                        fontWeight: FontWeight.w900,
                                        color: MementoTheme.parchment,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),

                        // Draggable Sticky Notes, Photos & Audio Cards
                        for (final entry in entries)
                          Positioned(
                            left: entry.posX,
                            top: entry.posY,
                            child: _buildCanvasCard(entry),
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              // Pin Mode Banner
              if (_pinMode)
                Positioned(
                  top: 10,
                  left: 14,
                  right: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: MementoTheme.leather,
                      border: Border.all(color: MementoTheme.ink, width: 2),
                      boxShadow: MementoTheme.hardShadow,
                    ),
                    child: Text(
                      _pinSourceId == null
                          ? 'PIN MODE: TAP FIRST CARD PIN'
                          : 'PIN MODE: TAP TARGET CARD PIN TO STRING THREAD',
                      style: const TextStyle(
                        fontFamily: MementoTheme.monoFont,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: MementoTheme.parchment,
                      ),
                    ),
                  ),
                ),

              // Floating Retro Zoom Controls (- / FIT / +)
              Positioned(
                right: 12,
                bottom: 12,
                child: Container(
                  decoration: BoxDecoration(
                    color: MementoTheme.surface,
                    border: Border.all(color: MementoTheme.ink, width: 2),
                    boxShadow: MementoTheme.hardShadow,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ZoomBtn(
                        label: '-',
                        onTap: () => _zoomBy(0.8),
                      ),
                      Container(width: 2, height: 30, color: MementoTheme.ink),
                      _ZoomBtn(
                        label: 'FIT',
                        onTap: () => _fitFullBoard(entries),
                      ),
                      Container(width: 2, height: 30, color: MementoTheme.ink),
                      _ZoomBtn(
                        label: '+',
                        onTap: () => _zoomBy(1.25),
                      ),
                    ],
                  ),
                ),
              ),

              // Dismissible Compact Empty Canvas Hint
              if (entries.isEmpty && _showEmptyHint)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 300),
                      child: PixelPanel(
                        headerTitle: 'BLANK CASE BOARD',
                        headerTrailing: InkWell(
                          onTap: () => setState(() => _showEmptyHint = false),
                          child: const Padding(
                            padding: EdgeInsets.all(2),
                            child: Icon(
                              Icons.close,
                              size: 16,
                              color: MementoTheme.parchment,
                            ),
                          ),
                        ),
                        child: const Text(
                          'Tap +NOTE, +PHOTO, or +AUDIO below to pin evidence anywhere on this canvas, drag cards freely, and string connector pins.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11, height: 1.4),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          bottomNavigationBar: Container(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
            decoration: const BoxDecoration(
              color: MementoTheme.sage,
              border: Border(top: BorderSide(color: MementoTheme.ink, width: 2)),
            ),
            child: SafeArea(
              top: false,
              child: Wrap(
                alignment: WrapAlignment.spaceEvenly,
                spacing: 6,
                runSpacing: 6,
                children: [
                  _DockButton(
                    icon: Icons.sticky_note_2_outlined,
                    label: '+NOTE',
                    onTap: _addStickyNote,
                  ),
                  _DockButton(
                    icon: Icons.photo_camera_outlined,
                    label: '+PHOTO',
                    onTap: () => _showPhotoSourcePicker(),
                  ),
                  _DockButton(
                    icon: Icons.mic_none_rounded,
                    label: '+AUDIO',
                    onTap: _openAudioRecorderSheet,
                  ),
                  _DockButton(
                    icon: Icons.push_pin_outlined,
                    label: _pinMode ? 'PIN:ON' : 'PIN',
                    active: _pinMode,
                    onTap: () => setState(() {
                      _pinMode = !_pinMode;
                      _pinSourceId = null;
                    }),
                  ),
                  _DockButton(
                    icon: Icons.auto_awesome,
                    label: 'BOARD AI',
                    accent: true,
                    onTap: () => _openBoardAISheet(project, entries, connections),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCanvasCard(FieldEntry entry) {
    final isSelected = _selectedEntryId == entry.id;
    final isPinSource = _pinSourceId == entry.id;
    final isBusy = _busyEntryId == entry.id;

    final pinColor = switch (entry.evidenceStatus) {
      EvidenceStatus.verified => MementoTheme.navy,
      EvidenceStatus.aiInterpretation => MementoTheme.leather,
      EvidenceStatus.recorded => MementoTheme.ink,
    };

    final bgColor =
        entry.cardTint == 'sage' ? MementoTheme.sage : MementoTheme.surface;

    return GestureDetector(
      onTap: () {
        if (_pinMode) {
          _handlePinTap(entry);
        } else {
          setState(() => _selectedEntryId = isSelected ? null : entry.id);
        }
      },
      onPanStart: (_) {
        setState(() {
          _dragPositions[entry.id] = Offset(entry.posX, entry.posY);
        });
      },
      onPanUpdate: (details) {
        final scale = _transformController.value.getMaxScaleOnAxis();
        final current =
            _dragPositions[entry.id] ?? Offset(entry.posX, entry.posY);
        final nx = (current.dx + details.delta.dx / scale)
            .clamp(8.0, _canvasSize - 250);
        final ny = (current.dy + details.delta.dy / scale)
            .clamp(8.0, _canvasSize - 250);
        setState(() {
          _dragPositions[entry.id] = Offset(nx, ny);
        });
      },
      onPanEnd: (_) async {
        final finalPos = _dragPositions[entry.id];
        if (finalPos == null) return;
        await widget.repository.saveEntry(
          entry.copyWith(posX: finalPos.dx, posY: finalPos.dy),
        );
        if (mounted) {
          setState(() => _dragPositions.remove(entry.id));
        }
      },
      child: SizedBox(
        width: _cardWidth,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
              decoration: BoxDecoration(
                color: bgColor,
                border: Border.all(
                  color: isPinSource
                      ? MementoTheme.rose
                      : (isSelected ? MementoTheme.leather : MementoTheme.ink),
                  width: isSelected || isPinSource ? 3 : 2,
                ),
                boxShadow: MementoTheme.hardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        color: MementoTheme.navy,
                        child: Text(
                          '#${entry.orderIndex + 1}',
                          style: const TextStyle(
                            fontFamily: MementoTheme.monoFont,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            color: MementoTheme.parchment,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          entry.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: MementoTheme.monoFont,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: MementoTheme.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _buildMediaPreview(entry),
                  if (entry.content.isNotEmpty)
                    Text(
                      entry.content,
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: MementoTheme.monoFont,
                        fontSize: 11,
                        height: 1.4,
                        color: MementoTheme.ink,
                      ),
                    ),
                  if (entry.aiSummary != null) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: MementoTheme.parchment,
                        border: Border.all(color: MementoTheme.ink, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InferenceBadge(
                            source: entry.aiInferenceSource,
                            modelUsed: entry.aiModelUsed,
                            compact: true,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            entry.aiSummary!,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 10, height: 1.35),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (entry.tags.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: entry.tags
                          .take(3)
                          .map((t) => Text(
                                '#$t',
                                style: const TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  color: MementoTheme.leather,
                                ),
                              ))
                          .toList(),
                    ),
                  ],

                  // Inline AI + TTS + Pin Action Strip when selected
                  if (isSelected) ...[
                    const SizedBox(height: 8),
                    const Divider(height: 1),
                    const SizedBox(height: 6),
                    if (isBusy)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 4),
                        child: LinearProgressIndicator(
                          color: MementoTheme.leather,
                          backgroundColor: MementoTheme.parchment,
                        ),
                      )
                    else
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          if (entry.type == EntryType.audio ||
                              entry.type == EntryType.voiceNote)
                            _MiniAction(
                              label: 'PLAY',
                              onTap: () => showAudioPlayerDrawer(context, entry),
                            ),
                          _MiniAction(
                            label: 'EDIT',
                            onTap: () => _openEditCardSheet(entry),
                          ),
                          _MiniAction(
                            label: 'IMPROVE',
                            onTap: () => _improveCardText(entry),
                          ),
                          _MiniAction(
                            label: 'TAG/AI',
                            onTap: () => _categoriseCard(entry),
                          ),
                          _MiniAction(
                            label: 'PIN',
                            onTap: () => _handlePinTap(entry),
                          ),
                          _MiniAction(
                            label: 'STATUS',
                            onTap: () => _cycleStatus(entry),
                          ),
                          _MiniAction(
                            label: 'DEL',
                            danger: true,
                            onTap: () =>
                                widget.repository.deleteEntry(entry.id),
                          ),
                        ],
                      ),
                  ],
                ],
              ),
            ),

            // Gamified Push-Pin at Top Center
            Positioned(
              top: 0,
              left: _cardWidth / 2 - 10,
              child: GestureDetector(
                onTap: () => _handlePinTap(entry),
                child: Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isPinSource ? MementoTheme.rose : pinColor,
                    border: Border.all(color: MementoTheme.ink, width: 2),
                  ),
                  child: Container(
                    width: 6,
                    height: 6,
                    color: MementoTheme.parchment,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openConnectionInspector(EvidenceConnection conn) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          EvidenceConnection.relationshipToWire(conn.relationship)
              .replaceAll('_', ' ')
              .toUpperCase(),
          style: const TextStyle(
            fontFamily: MementoTheme.monoFont,
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: MementoTheme.navy,
          ),
        ),
        content: Text(
          '${conn.rationale}\n\nSTATUS: ${conn.status.toUpperCase()}',
          style: const TextStyle(fontSize: 12, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () {
              widget.repository.deleteConnection(conn.id);
              Navigator.pop(ctx);
            },
            child: const Text('CUT THREAD'),
          ),
          if (conn.status != 'approved')
            FilledButton(
              onPressed: () {
                widget.repository
                    .saveConnection(conn.copyWith(status: 'approved'));
                Navigator.pop(ctx);
              },
              child: const Text('LOCK PIN'),
            ),
        ],
      ),
    );
  }

  Future<void> _showPhotoSourcePicker() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: MementoTheme.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: MementoTheme.ink, width: 2),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _addPhotoCard(ImageSource.camera);
                  },
                  icon: const Icon(Icons.photo_camera_outlined, size: 16),
                  label: const Text('CAMERA'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _addPhotoCard(ImageSource.gallery);
                  },
                  icon: const Icon(Icons.photo_library_outlined, size: 16),
                  label: const Text('GALLERY'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  const _DockButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final bg = active
        ? MementoTheme.navy
        : (accent ? MementoTheme.leather : MementoTheme.surface);
    final fg = (active || accent) ? MementoTheme.parchment : MementoTheme.ink;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: bg,
          border: Border.all(color: MementoTheme.ink, width: 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontFamily: MementoTheme.monoFont,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ZoomBtn extends StatelessWidget {
  const _ZoomBtn({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: MementoTheme.monoFont,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            color: MementoTheme.navy,
          ),
        ),
      ),
    );
  }
}

class _MiniAction extends StatelessWidget {
  const _MiniAction({
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: danger ? MementoTheme.rose : MementoTheme.navy,
          border: Border.all(color: MementoTheme.ink, width: 1.5),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: MementoTheme.monoFont,
            fontSize: 8,
            fontWeight: FontWeight.w900,
            color: MementoTheme.parchment,
          ),
        ),
      ),
    );
  }
}
