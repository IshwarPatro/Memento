import 'package:flutter/material.dart';

import '../../domain/models/memento_models.dart';
import 'theme.dart';

/// Iconic retro-pixel computer desktop folder widget:
/// - Stepped top-left folder tab
/// - Peeking parchment dossier sheet
/// - Leather-brown/sage pixel folder body with 2px black outline & hard 3px shadow
/// - Per-folder Cloud Sync toggle badge (CLOUD vs LOCAL)
class ManilaFolderCard extends StatelessWidget {
  const ManilaFolderCard({
    super.key,
    required this.project,
    required this.caseNumber,
    required this.noteCount,
    required this.pinCount,
    required this.onTap,
    required this.onDelete,
    required this.onToggleCloud,
  });

  final Project project;
  final int caseNumber;
  final int noteCount;
  final int pinCount;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onToggleCloud;

  @override
  Widget build(BuildContext context) {
    final tabCode = '#${caseNumber.toString().padLeft(2, '0')}';

    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top row: stepped classic folder tab + delete square
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Folder Tab (left 52% width)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: const BoxDecoration(
                  color: MementoTheme.leather,
                  border: Border(
                    top: BorderSide(color: MementoTheme.ink, width: 2),
                    left: BorderSide(color: MementoTheme.ink, width: 2),
                    right: BorderSide(color: MementoTheme.ink, width: 2),
                  ),
                ),
                child: Text(
                  tabCode,
                  style: const TextStyle(
                    fontFamily: MementoTheme.monoFont,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: MementoTheme.parchment,
                  ),
                ),
              ),
              // Stepped pixel shoulder connecting tab to folder back
              Container(
                width: 10,
                height: 12,
                decoration: const BoxDecoration(
                  color: MementoTheme.leather,
                  border: Border(
                    top: BorderSide(color: MementoTheme.ink, width: 2),
                    right: BorderSide(color: MementoTheme.ink, width: 2),
                  ),
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: onDelete,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: MementoTheme.surface,
                    border: Border.all(color: MementoTheme.ink, width: 2),
                  ),
                  child: const Icon(
                    Icons.close,
                    size: 12,
                    color: MementoTheme.ink,
                  ),
                ),
              ),
            ],
          ),

          // Back of folder + peeking parchment paper
          Container(
            decoration: BoxDecoration(
              color: MementoTheme.leather,
              border: Border.all(color: MementoTheme.ink, width: 2),
              boxShadow: MementoTheme.hardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Peeking white/cream file papers inside the folder
                Container(
                  margin: const EdgeInsets.fromLTRB(6, 5, 6, 0),
                  height: 7,
                  decoration: const BoxDecoration(
                    color: MementoTheme.surface,
                    border: Border(
                      top: BorderSide(color: MementoTheme.ink, width: 2),
                      left: BorderSide(color: MementoTheme.ink, width: 2),
                      right: BorderSide(color: MementoTheme.ink, width: 2),
                    ),
                  ),
                ),

                // Front Folder Flap (Sage / Archival paper body)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: MementoTheme.sage,
                    border: Border(
                      top: BorderSide(color: MementoTheme.ink, width: 2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Stamped Label Strip
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: MementoTheme.surface,
                          border: Border.all(color: MementoTheme.ink, width: 1.5),
                        ),
                        child: Text(
                          project.title.toUpperCase(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: MementoTheme.monoFont,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: MementoTheme.navy,
                            height: 1.25,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$noteCount NOTES · $pinCount PINS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: MementoTheme.monoFont,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: MementoTheme.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Per-folder Cloud Sync toggle button
                      InkWell(
                        onTap: onToggleCloud,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: project.syncToCloud
                                ? MementoTheme.navy
                                : MementoTheme.parchment,
                            border: Border.all(color: MementoTheme.ink, width: 1.5),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                project.syncToCloud
                                    ? Icons.cloud_done_outlined
                                    : Icons.sd_storage_outlined,
                                size: 11,
                                color: project.syncToCloud
                                    ? MementoTheme.parchment
                                    : MementoTheme.ink,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                project.syncToCloud ? 'CLOUD' : 'LOCAL',
                                style: TextStyle(
                                  fontFamily: MementoTheme.monoFont,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w900,
                                  color: project.syncToCloud
                                      ? MementoTheme.parchment
                                      : MementoTheme.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
