import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../data/repositories/memento_repository.dart';
import '../../../domain/models/memento_models.dart';
import '../../core/badges.dart';
import '../../core/theme.dart';

class ConnectionsTab extends StatefulWidget {
  const ConnectionsTab({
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
  State<ConnectionsTab> createState() => _ConnectionsTabState();
}

class _ConnectionsTabState extends State<ConnectionsTab> {
  bool _discovering = false;

  Future<void> _discoverWithAI() async {
    if (widget.entries.length < 2) return;
    setState(() => _discovering = true);
    try {
      final res = await widget.repository.ai.suggestConnections(
        projectId: widget.project.id,
        ownerId: widget.repository.userId,
        entries: widget.entries,
        existing: widget.connections,
      );
      for (final conn in res.data) {
        await widget.repository.saveConnection(conn);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('AI error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _discovering = false);
    }
  }

  Future<void> _showManualLinkDialog() async {
    if (widget.entries.length < 2) return;
    var src = widget.entries[0].id;
    var tgt = widget.entries[1].id;
    var rel = ConnectionType.supports;
    final rationaleCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: MementoTheme.surface,
          title: const Text('Link Evidence Manually'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: src,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Source Entry'),
                  items: widget.entries
                      .map((e) => DropdownMenuItem(
                            value: e.id,
                            child: Text(e.title, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) => setLocal(() => src = v ?? src),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<ConnectionType>(
                  initialValue: rel,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Relationship'),
                  items: ConnectionType.values
                      .map((r) => DropdownMenuItem(
                            value: r,
                            child: Text(
                              EvidenceConnection.relationshipToWire(r)
                                  .replaceAll('_', ' '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ))
                      .toList(),
                  onChanged: (v) => setLocal(() => rel = v ?? rel),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: tgt,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Target Entry'),
                  items: widget.entries
                      .map((e) => DropdownMenuItem(
                            value: e.id,
                            child: Text(e.title, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) => setLocal(() => tgt = v ?? tgt),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: rationaleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Rationale',
                    hintText: 'Why are these connected?',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Link'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && src != tgt) {
      await widget.repository.saveConnection(
        EvidenceConnection(
          id: 'conn-${const Uuid().v4().substring(0, 8)}',
          projectId: widget.project.id,
          ownerId: widget.repository.userId,
          sourceEntryId: src,
          targetEntryId: tgt,
          relationship: rel,
          rationale: rationaleCtrl.text.trim().isEmpty
              ? 'Linked manually by researcher.'
              : rationaleCtrl.text.trim(),
          status: 'approved',
          createdBy: 'user',
          createdAt: DateTime.now(),
        ),
      );
    }
  }

  Color _relColor(ConnectionType r) => switch (r) {
        ConnectionType.contradicts => MementoTheme.rose,
        ConnectionType.supports => MementoTheme.emerald,
        ConnectionType.sameLocation => MementoTheme.amber,
        ConnectionType.sameEvent => MementoTheme.sky,
        ConnectionType.samePerson => Colors.purpleAccent,
        ConnectionType.sameTopic => MementoTheme.textMuted,
      };

  @override
  Widget build(BuildContext context) {
    final entryMap = {for (final e in widget.entries) e.id: e};
    final suggested =
        widget.connections.where((c) => c.status == 'suggested').toList();
    final approved =
        widget.connections.where((c) => c.status == 'approved').toList();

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
                  'CONNECTED MEMORIES',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: MementoTheme.navy,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'AI-suggested links stay pending until you approve them so AI never turns a hypothesis into a claimed fact.',
                  style: TextStyle(fontSize: 12, color: MementoTheme.textMuted),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _discovering ? null : _discoverWithAI,
                      icon: _discovering
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: MementoTheme.bg),
                            )
                          : const Icon(Icons.auto_awesome, size: 16),
                      label: Text(
                        _discovering ? 'Analysing...' : 'Suggest Links (AI)',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _showManualLinkDialog,
                      icon: const Icon(Icons.add_link, size: 16),
                      label: const Text('Manual'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (suggested.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'AWAITING APPROVAL (${suggested.length})',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: MementoTheme.amber,
            ),
          ),
          const SizedBox(height: 8),
          for (final c in suggested)
            _ConnectionCard(
              connection: c,
              sourceTitle: entryMap[c.sourceEntryId]?.title ?? c.sourceEntryId,
              targetTitle: entryMap[c.targetEntryId]?.title ?? c.targetEntryId,
              color: _relColor(c.relationship),
              isSuggested: true,
              onApprove: () => widget.repository
                  .saveConnection(c.copyWith(status: 'approved')),
              onDelete: () => widget.repository.deleteConnection(c.id),
            ),
        ],
        const SizedBox(height: 16),
        Text(
          'APPROVED EVIDENCE THREADS (${approved.length})',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
            color: MementoTheme.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        for (final c in approved)
          _ConnectionCard(
            connection: c,
            sourceTitle: entryMap[c.sourceEntryId]?.title ?? c.sourceEntryId,
            targetTitle: entryMap[c.targetEntryId]?.title ?? c.targetEntryId,
            color: _relColor(c.relationship),
            isSuggested: false,
            onDelete: () => widget.repository.deleteConnection(c.id),
          ),
      ],
    );
  }
}

class _ConnectionCard extends StatelessWidget {
  const _ConnectionCard({
    required this.connection,
    required this.sourceTitle,
    required this.targetTitle,
    required this.color,
    required this.isSuggested,
    this.onApprove,
    required this.onDelete,
  });

  final EvidenceConnection connection;
  final String sourceTitle;
  final String targetTitle;
  final Color color;
  final bool isSuggested;
  final VoidCallback? onApprove;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final label = EvidenceConnection.relationshipToWire(connection.relationship)
        .replaceAll('_', ' ')
        .toUpperCase();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(
          color: isSuggested ? MementoTheme.leather : MementoTheme.border,
          width: 2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: MementoTheme.navy,
                    border: Border.all(color: color, width: 2),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
                if (connection.inferenceSource != null)
                  InferenceBadge(
                    source: connection.inferenceSource!,
                    compact: true,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              sourceTitle,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: MementoTheme.ink),
            ),
            const Text('↕', style: TextStyle(color: MementoTheme.leather)),
            Text(
              targetTitle,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: MementoTheme.ink),
            ),
            const SizedBox(height: 8),
            Text(
              connection.rationale,
              style: const TextStyle(
                fontSize: 12,
                color: MementoTheme.greyDark,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (isSuggested && onApprove != null) ...[
                  FilledButton.icon(
                    onPressed: onApprove,
                    style: FilledButton.styleFrom(
                      backgroundColor: MementoTheme.emerald,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                    ),
                    icon: const Icon(Icons.check, size: 15),
                    label: const Text('Approve', style: TextStyle(fontSize: 12)),
                  ),
                  const SizedBox(width: 8),
                ],
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.close, size: 15, color: MementoTheme.rose),
                  label: Text(
                    isSuggested ? 'Dismiss' : 'Remove',
                    style: const TextStyle(fontSize: 12, color: MementoTheme.rose),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
