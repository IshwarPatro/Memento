import 'package:flutter/material.dart';

import 'theme.dart';

/// Classic retro computer window panel:
/// - 0px square corners, 2px black border, hard 3px black offset shadow
/// - Archival Navy (#0A2947) window title bar with retro pixel window controls
/// - Light warm paper (#F9F1E2) or sage (#D3D4C0) interior
class PixelPanel extends StatelessWidget {
  const PixelPanel({
    super.key,
    required this.child,
    this.headerTitle,
    this.headerTrailing,
    this.padding = const EdgeInsets.all(14),
    this.borderColor = MementoTheme.ink,
    this.backgroundColor = MementoTheme.surface,
    this.onTap,
  });

  final Widget child;
  final String? headerTitle;
  final Widget? headerTrailing;
  final EdgeInsetsGeometry padding;
  final Color borderColor;
  final Color backgroundColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(color: borderColor, width: 2),
        boxShadow: MementoTheme.hardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (headerTitle != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: const BoxDecoration(
                color: MementoTheme.navy,
                border: Border(
                  bottom: BorderSide(color: MementoTheme.ink, width: 2),
                ),
              ),
              child: Row(
                children: [
                  // Classic retro computer pixel window chrome squares
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: MementoTheme.parchment,
                      border: Border.all(color: MementoTheme.ink, width: 1),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: MementoTheme.leather,
                      border: Border.all(color: MementoTheme.ink, width: 1),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      headerTitle!.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: MementoTheme.monoFont,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                        color: MementoTheme.parchment,
                      ),
                    ),
                  ),
                  if (headerTrailing != null) headerTrailing!,
                ],
              ),
            ),
          Padding(padding: padding, child: child),
        ],
      ),
    );

    if (onTap == null) return content;
    return GestureDetector(onTap: onTap, child: content);
  }
}

/// Rectangular 0px retro pixel tag with 2px black border and 4x4 square pixel dot.
class PixelTag extends StatelessWidget {
  const PixelTag({
    super.key,
    required this.label,
    this.dotColor = MementoTheme.leather,
    this.backgroundColor = MementoTheme.sage,
    this.textColor = MementoTheme.ink,
  });

  final String label;
  final Color dotColor;
  final Color backgroundColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(color: MementoTheme.ink, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 5, height: 5, color: dotColor),
          const SizedBox(width: 6),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontFamily: MementoTheme.monoFont,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
