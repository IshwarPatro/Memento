import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../data/repositories/memento_repository.dart';
import '../../../domain/models/memento_models.dart';
import '../../core/badges.dart';
import '../../core/theme.dart';

class TimelineTab extends StatefulWidget {
  const TimelineTab({
    super.key,
    required this.repository,
    required this.project,
    required this.entries,
  });

  final MementoRepository repository;
  final Project project;
  final List<FieldEntry> entries;

  @override
  State<TimelineTab> createState() => _TimelineTabState();
}

class _TimelineTabState extends State<TimelineTab> {
  String _search = '';
  EntryType? _typeFilter;
  String? _processingId;

  Future<void> _analyseEntry(FieldEntry entry) async {
    setState(() => _processingId = entry.id);
    try {
      final res = await widget.repository.ai.organiseNote(
        projectId: widget.project.id,
        noteText: '${entry.title}\n${entry.content}',
      );
      final mergedTags = {...entry.tags, ...res.data.tags}.toList();
      await widget.repository.saveEntry(
        entry.copyWith(
          aiSummary: res.data.summary,
          aiSuggestedTitle: res.data.title,
          tags: mergedTags,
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
      if (mounted) setState(() => _processingId = null);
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

  IconData _iconFor(EntryType t) => switch (t) {
        EntryType.text => Icons.description_outlined,
        EntryType.image => Icons.photo_camera_outlined,
        EntryType.audio => Icons.mic_none_rounded,
        EntryType.voiceNote => Icons.graphic_eq_rounded,
        EntryType.video => Icons.videocam_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final q = _search.trim().toLowerCase();
    final filtered = widget.entries.where((e) {
      if (_typeFilter != null && e.type != _typeFilter) return false;
      if (q.isEmpty) return true;
      return e.title.toLowerCase().contains(q) ||
          e.content.toLowerCase().contains(q) ||
          (e.aiSummary?.toLowerCase().contains(q) ?? false) ||
          e.tags.any((t) => t.toLowerCase().contains(q));
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              TextField(
                onChanged: (v) => setState(() => _search = v),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search, size: 18),
                  hintText: 'Search notes, tags, AI summaries...',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    FilterChip(
                      label: Text(
                        'All',
                        style: TextStyle(
                          color: _typeFilter == null
                              ? MementoTheme.parchment
                              : MementoTheme.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      selected: _typeFilter == null,
                      onSelected: (_) => setState(() => _typeFilter = null),
                    ),
                    const SizedBox(width: 6),
                    for (final t in EntryType.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: FilterChip(
                          label: Text(
                            t.name,
                            style: TextStyle(
                              color: _typeFilter == t
                                  ? MementoTheme.parchment
                                  : MementoTheme.ink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          selected: _typeFilter == t,
                          onSelected: (_) => setState(
                            () => _typeFilter = _typeFilter == t ? null : t,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text(
                    'No entries match your filter.',
                    style: TextStyle(color: MementoTheme.textMuted),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: filtered.length,
                  itemBuilder: (context, idx) {
                    final entry = filtered[idx];
                    final isBusy = _processingId == entry.id;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  _iconFor(entry.type),
                                  color: MementoTheme.amber,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entry.title,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: MementoTheme.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${DateFormat('MMM d, HH:mm').format(entry.capturedAt)} · ${entry.id}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: MementoTheme.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                    color: MementoTheme.textMuted,
                                  ),
                                  onPressed: () =>
                                      widget.repository.deleteEntry(entry.id),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                EvidenceStatusBadge(
                                    status: entry.evidenceStatus),
                                SyncStatusBadge(status: entry.uploadStatus),
                                if (entry.location?.label != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: MementoTheme.surfaceAlt,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      entry.location!.label!,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: MementoTheme.amber,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              entry.content,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.45,
                                color: MementoTheme.ink,
                              ),
                            ),
                            if (entry.aiSummary != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: MementoTheme.sage,
                                  border: Border.all(
                                    color: MementoTheme.ink,
                                    width: 2,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          'AI INTERPRETATION',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.6,
                                            color: MementoTheme.navy,
                                          ),
                                        ),
                                        InferenceBadge(
                                          source: entry.aiInferenceSource,
                                          modelUsed: entry.aiModelUsed,
                                          compact: true,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      entry.aiSummary!,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: MementoTheme.ink,
                                        height: 1.4,
                                      ),
                                    ),
                                    if (entry.aiNeedsVerification)
                                      const Padding(
                                        padding: EdgeInsets.only(top: 6),
                                        child: Text(
                                          '⚠ Needs independent verification',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: MementoTheme.amber,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                            if (entry.tags.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: entry.tags
                                    .map((t) => Text(
                                          '#$t',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: MementoTheme.textMuted,
                                          ),
                                        ))
                                    .toList(),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed:
                                      isBusy ? null : () => _analyseEntry(entry),
                                  icon: isBusy
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        )
                                      : const Icon(Icons.auto_awesome,
                                          size: 14, color: MementoTheme.amber),
                                  label: Text(
                                    entry.aiSummary != null
                                        ? 'Re-run AI'
                                        : 'Organise with AI',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _cycleStatus(entry),
                                  icon: const Icon(Icons.verified_outlined,
                                      size: 14, color: MementoTheme.emerald),
                                  label: const Text(
                                    'Cycle Status',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
