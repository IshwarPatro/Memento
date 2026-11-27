import 'package:flutter/material.dart';

import '../../domain/models/memento_models.dart';
import 'pixel_widgets.dart';
import 'theme.dart';

class InferenceBadge extends StatelessWidget {
  const InferenceBadge({
    super.key,
    required this.source,
    this.modelUsed,
    this.compact = false,
  });

  final InferenceSource source;
  final String? modelUsed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (source == InferenceSource.none) return const SizedBox.shrink();

    final isLocal = source == InferenceSource.onDevice;
    final label = isLocal
        ? (compact ? 'LOCAL:NANO' : 'ON-DEVICE · LOCAL')
        : (compact ? 'CLOUD:GEMINI' : 'CLOUD · GEMINI');

    return Tooltip(
      message: modelUsed ?? label,
      child: PixelTag(
        label: label,
        dotColor: isLocal ? MementoTheme.parchment : MementoTheme.leather,
        backgroundColor: MementoTheme.navy,
        textColor: MementoTheme.parchment,
      ),
    );
  }
}

class EvidenceStatusBadge extends StatelessWidget {
  const EvidenceStatusBadge({super.key, required this.status});

  final EvidenceStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color dot, Color bg, Color fg, String label) = switch (status) {
      EvidenceStatus.verified => (
          MementoTheme.parchment,
          MementoTheme.navy,
          MementoTheme.parchment,
          'VERIFIED',
        ),
      EvidenceStatus.aiInterpretation => (
          MementoTheme.parchment,
          MementoTheme.leather,
          MementoTheme.parchment,
          'UNVERIFIED',
        ),
      EvidenceStatus.recorded => (
          MementoTheme.ink,
          MementoTheme.sage,
          MementoTheme.ink,
          'RECORDED',
        ),
    };

    return PixelTag(
      label: label,
      dotColor: dot,
      backgroundColor: bg,
      textColor: fg,
    );
  }
}

class SyncStatusBadge extends StatelessWidget {
  const SyncStatusBadge({super.key, required this.status});

  final UploadStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color dot, String label) = switch (status) {
      UploadStatus.synced => (MementoTheme.greyDark, 'SYNCED'),
      UploadStatus.pending => (MementoTheme.leather, 'OFFLINE'),
      UploadStatus.uploading => (MementoTheme.navy, 'SYNCING'),
      UploadStatus.failed => (MementoTheme.rose, 'RETRY'),
    };

    return PixelTag(
      label: label,
      dotColor: dot,
      backgroundColor: MementoTheme.parchment,
      textColor: MementoTheme.ink,
    );
  }
}
