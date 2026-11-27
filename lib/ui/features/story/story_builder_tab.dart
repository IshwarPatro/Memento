import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/repositories/memento_repository.dart';
import '../../../domain/models/memento_models.dart';
import '../../core/badges.dart';
import '../../core/theme.dart';

class StoryBuilderTab extends StatefulWidget {
  const StoryBuilderTab({
    super.key,
    required this.repository,
    required this.project,
    required this.entries,
    required this.connections,
  });

  final MementoRepository repository;
  final Project project;
  final List<FieldEntry> entries;
  final List<EvidenceConnection> connections;

  @override
  State<StoryBuilderTab> createState() => _StoryBuilderTabState();
}

class _StoryBuilderTabState extends State<StoryBuilderTab> {
  StoryFormat _format = StoryFormat.documentaryOutline;
  bool _generating = false;
  StoryDocument? _activeStory;

  @override
  void initState() {
    super.initState();
    final existing = widget.repository.storiesForProject(widget.project.id);
    if (existing.isNotEmpty) {
      _activeStory = existing.first;
    }
  }

  Future<void> _generate() async {
    if (widget.entries.isEmpty) return;
    setState(() => _generating = true);
    try {
      final res = await widget.repository.ai.generateStoryOutline(
        project: widget.project,
        ownerId: widget.repository.userId,
        entries: widget.entries,
        connections: widget.connections,
        format: _format,
      );
      await widget.repository.saveStory(res.data);
      setState(() => _activeStory = res.data);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('AI error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _copyMarkdown() async {
    final doc = _activeStory;
    if (doc == null) return;
    final buf = StringBuffer()
      ..writeln('# ${doc.title}')
      ..writeln()
      ..writeln('> Project: ${widget.project.title}')
      ..writeln();
    for (final s in doc.sections) {
      buf
        ..writeln('## ${s.heading}')
        ..writeln(s.content)
        ..writeln();
      if (s.citedEntryIds.isNotEmpty) {
        buf.writeln('**Citations:** ${s.citedEntryIds.join(', ')}');
        buf.writeln();
      }
    }
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Markdown dossier copied to clipboard!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'STORY BUILDER',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: MementoTheme.navy,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Synthesise ${widget.entries.length} entries into an editable outline with preserved evidence citations.',
                  style: const TextStyle(
                      fontSize: 12, color: MementoTheme.textMuted),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<StoryFormat>(
                  initialValue: _format,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Output Format'),
                  items: const [
                    DropdownMenuItem(
                      value: StoryFormat.documentaryOutline,
                      child: Text(
                        'Documentary Outline',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem(
                      value: StoryFormat.researchDossier,
                      child: Text(
                        'Investigative Research Dossier',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem(
                      value: StoryFormat.fieldReport,
                      child: Text(
                        'Editorial Field Report',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _format = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _generating ? null : _generate,
                        icon: _generating
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: MementoTheme.bg),
                              )
                            : const Icon(Icons.auto_awesome, size: 16),
                        label: Text(
                          _generating
                              ? 'Generating...'
                              : 'Generate with Gemini',
                        ),
                      ),
                    ),
                    if (_activeStory != null) ...[
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _copyMarkdown,
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: const Text('Copy .md'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (_activeStory == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                'Tap "Generate with Gemini" to turn your investigation into a structured story outline.',
                textAlign: TextAlign.center,
                style: TextStyle(color: MementoTheme.textMuted, fontSize: 13),
              ),
            ),
          )
        else ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _activeStory!.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: MementoTheme.navy,
                  ),
                ),
              ),
              InferenceBadge(
                source: _activeStory!.inferenceSource,
                modelUsed: _activeStory!.modelUsed,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final sec in _activeStory!.sections)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            sec.heading,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: MementoTheme.amber,
                            ),
                          ),
                        ),
                        EvidenceStatusBadge(status: sec.evidenceStatus),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      initialValue: sec.content,
                      maxLines: null,
                      style: const TextStyle(fontSize: 13, height: 1.45),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                      ),
                      onChanged: (val) {
                        final updated = _activeStory!.copyWith(
                          updatedAt: DateTime.now(),
                          sections: _activeStory!.sections
                              .map((s) =>
                                  s.id == sec.id ? s.copyWith(content: val) : s)
                              .toList(),
                        );
                        _activeStory = updated;
                        widget.repository.saveStory(updated);
                      },
                    ),
                    if (sec.citedEntryIds.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 5,
                        children: sec.citedEntryIds
                            .map((id) => Chip(
                                  label: Text(
                                    id,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: MementoTheme.amber,
                                    ),
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}
