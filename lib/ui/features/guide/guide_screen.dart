import 'package:flutter/material.dart';

import '../../core/pixel_widgets.dart';
import '../../core/theme.dart';

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'FIELD GUIDE',
          style: TextStyle(
            fontFamily: MementoTheme.monoFont,
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: MementoTheme.parchment,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          PixelPanel(
            headerTitle: '01 // CREATE AN INVESTIGATION',
            child: Text(
              'Tap "+ NEW CASE" on the Dashboard to start a workspace for your story, documentary, or field report. Each case keeps its own timeline, evidence links, research chat, and story drafts.',
              style: TextStyle(
                fontFamily: MementoTheme.monoFont,
                fontSize: 12,
                color: MementoTheme.ink,
                height: 1.5,
              ),
            ),
          ),
          SizedBox(height: 14),
          PixelPanel(
            headerTitle: '02 // CAPTURE FIELD EVIDENCE',
            child: Text(
              'Open the CAPTURE tab to log written observations, camera/gallery photos, audio notes, tags, and locations. Entries save locally first and sync to Firestore & Firebase Storage when online.',
              style: TextStyle(
                fontFamily: MementoTheme.monoFont,
                fontSize: 12,
                color: MementoTheme.ink,
                height: 1.5,
              ),
            ),
          ),
          SizedBox(height: 14),
          PixelPanel(
            headerTitle: '03 // SEPARATE EVIDENCE FROM AI',
            backgroundColor: MementoTheme.sage,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Memento enforces three distinct evidence states:',
                  style: TextStyle(
                    fontFamily: MementoTheme.monoFont,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: MementoTheme.navy,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  '• RECORDED: Raw observations, photos, or recordings you captured.\n'
                  '• UNVERIFIED: AI-generated suggestions or unconfirmed leads.\n'
                  '• VERIFIED: Facts you have independently checked and confirmed.',
                  style: TextStyle(
                    fontFamily: MementoTheme.monoFont,
                    fontSize: 12,
                    color: MementoTheme.ink,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 14),
          PixelPanel(
            headerTitle: '04 // CONNECTED MEMORIES',
            child: Text(
              'Use the LINKS tab to connect related observations, photos, and interviews (Supports, Contradicts, Same Location, Same Event). AI-suggested links stay pending until you approve them.',
              style: TextStyle(
                fontFamily: MementoTheme.monoFont,
                fontSize: 12,
                color: MementoTheme.ink,
                height: 1.5,
              ),
            ),
          ),
          SizedBox(height: 14),
          PixelPanel(
            headerTitle: '05 // RESEARCH & STORY BUILDER',
            child: Text(
              'Ask multi-turn questions in the RESEARCH tab (every answer cites exact entry IDs), then use the STORY tab to generate an editable Documentary Outline, Research Dossier, or Field Report and copy it as Markdown.',
              style: TextStyle(
                fontFamily: MementoTheme.monoFont,
                fontSize: 12,
                color: MementoTheme.ink,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
