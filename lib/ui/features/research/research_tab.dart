import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../data/repositories/memento_repository.dart';
import '../../../domain/models/memento_models.dart';
import '../../core/badges.dart';
import '../../core/theme.dart';

class ResearchTab extends StatefulWidget {
  const ResearchTab({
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
  State<ResearchTab> createState() => _ResearchTabState();
}

class _ResearchTabState extends State<ResearchTab> {
  final _inputCtrl = TextEditingController();
  final List<ResearchMessage> _messages = [];
  bool _loading = false;

  static const _quickPrompts = [
    'What contradictions exist across our collected evidence?',
    'Which claims remain unverified and need follow-up?',
    'Summarise the strongest physical and oral evidence chronologically.',
  ];

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  Future<void> _ask(String question) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty || _loading) return;

    final userMsg = ResearchMessage(
      id: 'm-${const Uuid().v4().substring(0, 6)}',
      isUser: true,
      content: trimmed,
      createdAt: DateTime.now(),
    );
    setState(() {
      _messages.add(userMsg);
      _loading = true;
    });
    _inputCtrl.clear();

    try {
      final res = await widget.repository.ai.askResearchAssistant(
        project: widget.project,
        question: trimmed,
        entries: widget.entries,
        connections: widget.connections,
        history: _messages.sublist(0, _messages.length - 1),
      );
      setState(() {
        _messages.add(ResearchMessage(
          id: 'm-${const Uuid().v4().substring(0, 6)}',
          isUser: false,
          content: res.data.answer,
          citedEntryIds: res.data.citedIds,
          inferenceSource: res.inferenceSource,
          modelUsed: res.modelUsed,
          createdAt: DateTime.now(),
        ));
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('AI error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: _messages.isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const Icon(
                      Icons.smart_toy_outlined,
                      size: 40,
                      color: MementoTheme.sky,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'AI RESEARCH ASSISTANT',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: MementoTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Multi-turn synthesis grounded in ${widget.entries.length} entries & ${widget.connections.length} connections via Firebase AI Logic.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: MementoTheme.textMuted,
                      ),
                    ),
                    const SizedBox(height: 18),
                    for (final p in _quickPrompts)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: OutlinedButton(
                          onPressed: () => _ask(p),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(p, style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                      ),
                  ],
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length + (_loading ? 1 : 0),
                  itemBuilder: (context, idx) {
                    if (_loading && idx == _messages.length) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Synthesising evidence with Gemini...',
                              style: TextStyle(
                                  fontSize: 12, color: MementoTheme.sky),
                            ),
                          ],
                        ),
                      );
                    }

                    final msg = _messages[idx];
                    return Align(
                      alignment: msg.isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 340),
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: msg.isUser
                              ? MementoTheme.leather
                              : MementoTheme.surface,
                          border: Border.all(
                            color: msg.isUser
                                ? MementoTheme.parchment
                                : MementoTheme.border,
                            width: 2,
                          ),
                          boxShadow: MementoTheme.hardShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!msg.isUser && msg.inferenceSource != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: InferenceBadge(
                                  source: msg.inferenceSource!,
                                  modelUsed: msg.modelUsed,
                                  compact: true,
                                ),
                              ),
                            Text(
                              msg.content,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.45,
                                color: msg.isUser
                                    ? MementoTheme.parchment
                                    : MementoTheme.ink,
                                fontWeight: msg.isUser
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                            if (msg.citedEntryIds.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 4,
                                runSpacing: 4,
                                children: msg.citedEntryIds
                                    .map((id) => Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: MementoTheme.surfaceAlt,
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            id,
                                            style: const TextStyle(
                                              fontSize: 10,
                                              color: MementoTheme.amber,
                                              fontFamily: 'monospace',
                                            ),
                                          ),
                                        ))
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          decoration: const BoxDecoration(
            color: MementoTheme.sage,
            border: Border(top: BorderSide(color: MementoTheme.ink, width: 2)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _inputCtrl,
                  onSubmitted: _ask,
                  decoration: const InputDecoration(
                    hintText: 'Ask about timelines, contradictions, leads...',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _loading ? null : () => _ask(_inputCtrl.text),
                style: IconButton.styleFrom(
                  backgroundColor: MementoTheme.amber,
                  foregroundColor: MementoTheme.bg,
                ),
                icon: const Icon(Icons.send_rounded, size: 18),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
