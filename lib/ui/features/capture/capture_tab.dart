import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../data/repositories/memento_repository.dart';
import '../../../domain/models/memento_models.dart';
import '../../core/badges.dart';
import '../../core/theme.dart';

class CaptureTab extends StatefulWidget {
  const CaptureTab({
    super.key,
    required this.repository,
    required this.project,
    required this.onSaved,
  });

  final MementoRepository repository;
  final Project project;
  final VoidCallback onSaved;

  @override
  State<CaptureTab> createState() => _CaptureTabState();
}

class _CaptureTabState extends State<CaptureTab> {
  final _titleCtrl = TextEditingController();
  final _contentCtrl = TextEditingController();
  final _tagsCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _picker = ImagePicker();

  EntryType _type = EntryType.text;
  EvidenceStatus _status = EvidenceStatus.recorded;

  Uint8List? _imageBytes;
  String? _imageName;

  bool _aiLoading = false;
  bool _saving = false;
  String? _aiSummary;
  InferenceSource _aiSource = InferenceSource.none;
  String? _aiModelUsed;
  bool _needsVerification = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    _tagsCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final file = await _picker.pickImage(source: source, imageQuality: 85);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _imageBytes = bytes;
      _imageName = file.name;
    });
  }

  Future<void> _runAI() async {
    setState(() => _aiLoading = true);
    try {
      if (_type == EntryType.image && _imageBytes != null) {
        final res = await widget.repository.ai.describeImage(
          projectId: widget.project.id,
          imageBytes: _imageBytes!,
          mimeType: 'image/jpeg',
          contextNote: _contentCtrl.text.trim(),
        );
        setState(() {
          if (_titleCtrl.text.trim().isEmpty) _titleCtrl.text = res.data.title;
          _aiSummary = res.data.summary;
          _tagsCtrl.text = res.data.tags.join(', ');
          _needsVerification = res.data.needsVerification;
          _aiSource = res.inferenceSource;
          _aiModelUsed = res.modelUsed;
        });
      } else {
        if (_contentCtrl.text.trim().isEmpty) {
          throw StateError('Write a field observation first.');
        }
        final res = await widget.repository.ai.organiseNote(
          projectId: widget.project.id,
          noteText: _contentCtrl.text.trim(),
        );
        setState(() {
          if (_titleCtrl.text.trim().isEmpty) _titleCtrl.text = res.data.title;
          _aiSummary = res.data.summary;
          _tagsCtrl.text = res.data.tags.join(', ');
          _needsVerification = res.data.needsVerification;
          _aiSource = res.inferenceSource;
          _aiModelUsed = res.modelUsed;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('AI error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _aiLoading = false);
    }
  }

  Future<void> _saveEntry() async {
    if (_titleCtrl.text.trim().isEmpty &&
        _contentCtrl.text.trim().isEmpty &&
        _imageBytes == null) {
      return;
    }

    setState(() => _saving = true);
    try {
      final now = DateTime.now();
      final tags = _tagsCtrl.text
          .split(',')
          .map((t) => t.trim().toLowerCase())
          .where((t) => t.isNotEmpty)
          .toList();

      final entry = FieldEntry(
        id: 'entry-${const Uuid().v4().substring(0, 8)}',
        projectId: widget.project.id,
        ownerId: widget.repository.userId,
        type: _type,
        title: _titleCtrl.text.trim().isEmpty
            ? '${_type.name} capture'
            : _titleCtrl.text.trim(),
        content: _contentCtrl.text.trim().isEmpty
            ? (_aiSummary ?? 'Captured field media.')
            : _contentCtrl.text.trim(),
        mediaMimeType: _imageBytes != null ? 'image/jpeg' : null,
        capturedAt: now,
        createdAt: now,
        updatedAt: now,
        location: _locationCtrl.text.trim().isEmpty
            ? null
            : GeoLocation(
                latitude: 0,
                longitude: 0,
                label: _locationCtrl.text.trim(),
              ),
        tags: tags,
        evidenceStatus: _status,
        uploadStatus: UploadStatus.pending,
        aiSummary: _aiSummary,
        aiNeedsVerification: _needsVerification,
        aiStatus: _aiSummary != null ? 'completed' : 'idle',
        aiInferenceSource: _aiSummary != null ? _aiSource : InferenceSource.none,
        aiModelUsed: _aiModelUsed,
      );

      await widget.repository.saveEntry(
        entry,
        mediaBytes: _imageBytes,
        fileName: _imageName,
      );

      _titleCtrl.clear();
      _contentCtrl.clear();
      _tagsCtrl.clear();
      _locationCtrl.clear();
      setState(() {
        _imageBytes = null;
        _imageName = null;
        _aiSummary = null;
        _aiSource = InferenceSource.none;
        _aiModelUsed = null;
      });
      widget.onSaved();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'CAPTURE FIELD EVIDENCE',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: MementoTheme.navy,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Saved locally first, then synced automatically to Firestore & Firebase Storage.',
          style: TextStyle(fontSize: 12, color: MementoTheme.textMuted),
        ),
        const SizedBox(height: 14),
        SegmentedButton<EntryType>(
          segments: const [
            ButtonSegment(value: EntryType.text, label: Text('Note')),
            ButtonSegment(value: EntryType.image, label: Text('Photo')),
            ButtonSegment(value: EntryType.audio, label: Text('Audio')),
            ButtonSegment(value: EntryType.voiceNote, label: Text('Voice')),
          ],
          selected: {_type},
          onSelectionChanged: (s) => setState(() => _type = s.first),
        ),
        if (_type == EntryType.image) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Gallery'),
                ),
              ),
            ],
          ),
          if (_imageBytes != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                _imageBytes!,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],
        ],
        const SizedBox(height: 14),
        TextField(
          controller: _titleCtrl,
          decoration: const InputDecoration(
            labelText: 'Title (optional — AI can suggest one)',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _contentCtrl,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Field Observation / Notes',
            hintText: 'Record what you observed without mixing speculation...',
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<EvidenceStatus>(
          initialValue: _status,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Evidence Classification'),
          items: const [
            DropdownMenuItem(
              value: EvidenceStatus.recorded,
              child: Text(
                'Recorded Evidence (Primary Capture)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            DropdownMenuItem(
              value: EvidenceStatus.verified,
              child: Text(
                'Verified Fact (Independently Checked)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            DropdownMenuItem(
              value: EvidenceStatus.aiInterpretation,
              child: Text(
                'Unverified Lead / Hypothesis',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _status = v);
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _tagsCtrl,
          decoration: const InputDecoration(
            labelText: 'Tags (comma-separated)',
            hintText: 'entrance, 1998, interview',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _locationCtrl,
          decoration: const InputDecoration(
            labelText: 'Location Label (optional)',
            hintText: 'e.g., South Wing Boiler Room',
          ),
        ),
        if (_aiSummary != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: MementoTheme.bg,
              border: Border.all(color: MementoTheme.leather, width: 2),
              boxShadow: MementoTheme.hardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'AI ORGANISATION PREVIEW',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: MementoTheme.amber,
                      ),
                    ),
                    InferenceBadge(
                      source: _aiSource,
                      modelUsed: _aiModelUsed,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _aiSummary!,
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _aiLoading ? null : _runAI,
                icon: _aiLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome,
                        size: 16, color: MementoTheme.amber),
                label: Text(_aiLoading ? 'Analysing...' : 'Organise with AI'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: _saving ? null : _saveEntry,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: Text(_saving ? 'Saving...' : 'Save Entry'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
