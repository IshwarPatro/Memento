import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../data/repositories/memento_repository.dart';
import '../../../data/services/edge_ai_service.dart';
import '../../../data/services/firebase_service.dart';
import '../../../domain/models/memento_models.dart';
import '../../core/manila_folder_card.dart';
import '../../core/pixel_widgets.dart';
import '../../core/theme.dart';
import '../ai_lab/hybrid_ai_lab_screen.dart';
import '../auth/account_screen.dart';
import '../canvas/case_canvas_screen.dart';
import '../guide/guide_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.repository});

  final MementoRepository repository;

  void _openBottomDrawer(BuildContext context) {
    final fb = FirebaseService.instance;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: MementoTheme.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: MementoTheme.ink, width: 2),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: const BoxDecoration(
                color: MementoTheme.navy,
                border: Border(
                  bottom: BorderSide(color: MementoTheme.ink, width: 2),
                ),
              ),
              child: Row(
                children: [
                  Container(width: 8, height: 8, color: MementoTheme.parchment),
                  const SizedBox(width: 4),
                  Container(width: 8, height: 8, color: MementoTheme.leather),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'MENU',
                      style: TextStyle(
                        fontFamily: MementoTheme.monoFont,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.4,
                        color: MementoTheme.parchment,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(sheetContext),
                    child: const Icon(
                      Icons.close,
                      size: 18,
                      color: MementoTheme.parchment,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PixelPanel(
                    backgroundColor: MementoTheme.parchment,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AccountScreen(),
                        ),
                      );
                    },
                    child: Row(
                      children: [
                        const Icon(Icons.account_circle_outlined,
                            size: 18, color: MementoTheme.navy),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            fb.isSignedInWithAccount
                                ? 'ACCOUNT (${fb.userDisplayLabel})'
                                : 'SIGN IN / CLOUD SYNC',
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
                        const Icon(Icons.chevron_right,
                            size: 18, color: MementoTheme.navy),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  PixelPanel(
                    backgroundColor: MementoTheme.surface,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              HybridAILabScreen(repository: repository),
                        ),
                      );
                    },
                    child: const Row(
                      children: [
                        Icon(Icons.auto_awesome,
                            size: 18, color: MementoTheme.leather),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'AI LAB',
                            style: TextStyle(
                              fontFamily: MementoTheme.monoFont,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: MementoTheme.ink,
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right,
                            size: 18, color: MementoTheme.navy),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  PixelPanel(
                    backgroundColor: MementoTheme.sage,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const GuideScreen(),
                        ),
                      );
                    },
                    child: const Row(
                      children: [
                        Icon(Icons.menu_book_outlined,
                            size: 18, color: MementoTheme.navy),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'GUIDE',
                            style: TextStyle(
                              fontFamily: MementoTheme.monoFont,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: MementoTheme.ink,
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right,
                            size: 18, color: MementoTheme.navy),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleFolderCloud(BuildContext context, Project project) async {
    if (!project.syncToCloud && !FirebaseService.instance.isSignedInWithAccount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sign in from Menu → Sign In to enable Cloud Sync.'),
        ),
      );
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const AccountScreen()),
      );
      return;
    }
    await repository.saveProject(
      project.copyWith(
        syncToCloud: !project.syncToCloud,
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final edge = EdgeAIService.instance;
    return ListenableBuilder(
      listenable:
          Listenable.merge([repository, FirebaseService.instance, edge]),
      builder: (context, _) {
        final projects = repository.projects;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    border: Border.all(color: MementoTheme.parchment, width: 1.5),
                  ),
                  child: Image.asset(
                    'assets/icon/memento_logo.png',
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.none,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Memento',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: MementoTheme.monoFont,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                      color: MementoTheme.parchment,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: InkWell(
                  onTap: () => _openBottomDrawer(context),
                  child: Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: MementoTheme.parchment,
                      border: Border.all(color: MementoTheme.ink, width: 2),
                    ),
                    child: const Icon(
                      Icons.menu,
                      size: 20,
                      color: MementoTheme.ink,
                    ),
                  ),
                ),
              ),
            ],
          ),
          floatingActionButton: Container(
            decoration: const BoxDecoration(boxShadow: MementoTheme.hardShadow),
            child: FloatingActionButton.extended(
              onPressed: () => _showCreateProjectDialog(context),
              icon: const Icon(Icons.create_new_folder_outlined, size: 18),
              label: const Text(
                'NEW FOLDER',
                style: TextStyle(
                  fontFamily: MementoTheme.monoFont,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.9,
                ),
              ),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              // Compact Home Screen Indicator to Download / Pause / Resume On-Device AI Model
              if (!edge.isReady) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: MementoTheme.sage,
                    border: Border.all(color: MementoTheme.ink, width: 2),
                    boxShadow: MementoTheme.hardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            color: MementoTheme.leather,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              edge.isInstalling
                                  ? 'DOWNLOADING AI (${edge.downloadProgress}%) · ${edge.downloadedSizeLabel}'
                                  : (edge.isPaused
                                      ? 'AI DOWNLOAD PAUSED (${edge.downloadProgress}%)'
                                      : 'OFFLINE AI MODEL NOT DOWNLOADED'),
                              style: const TextStyle(
                                fontFamily: MementoTheme.monoFont,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: MementoTheme.navy,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (edge.isInstalling)
                            InkWell(
                              onTap: edge.pauseDownload,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: MementoTheme.navy,
                                  border: Border.all(
                                      color: MementoTheme.ink, width: 2),
                                ),
                                child: const Text(
                                  'PAUSE',
                                  style: TextStyle(
                                    fontFamily: MementoTheme.monoFont,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    color: MementoTheme.parchment,
                                  ),
                                ),
                              ),
                            )
                          else
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  onTap: () async {
                                    try {
                                      await edge.installFromNetwork(
                                        url: FirebaseService
                                            .instance.edgeModelUrl,
                                      );
                                    } catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text('Download failed: $e'),
                                          ),
                                        );
                                      }
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: MementoTheme.leather,
                                      border: Border.all(
                                          color: MementoTheme.ink, width: 2),
                                    ),
                                    child: Text(
                                      edge.isPaused ? 'RESUME' : 'GET AI',
                                      style: const TextStyle(
                                        fontFamily: MementoTheme.monoFont,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                        color: MementoTheme.parchment,
                                      ),
                                    ),
                                  ),
                                ),
                                if (edge.isPaused) ...[
                                  const SizedBox(width: 6),
                                  InkWell(
                                    onTap: edge.cancelDownload,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: MementoTheme.surface,
                                        border: Border.all(
                                            color: MementoTheme.ink, width: 2),
                                      ),
                                      child: const Text(
                                        '✕',
                                        style: TextStyle(
                                          fontFamily: MementoTheme.monoFont,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w900,
                                          color: MementoTheme.rose,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                        ],
                      ),
                      if (edge.isInstalling || edge.isPaused) ...[
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: edge.downloadProgress > 0
                              ? edge.downloadProgress / 100.0
                              : (edge.isPaused ? 0.0 : null),
                          backgroundColor: MementoTheme.parchment,
                          color: edge.isPaused
                              ? MementoTheme.navy
                              : MementoTheme.leather,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              const Text(
                'CASE FOLDERS',
                style: TextStyle(
                  fontFamily: MementoTheme.monoFont,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: MementoTheme.navy,
                ),
              ),
              const SizedBox(height: 14),
              if (projects.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: GestureDetector(
                      onTap: () => _showCreateProjectDialog(context),
                      child: SizedBox(
                        width: 240,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Empty retro folder silhouette tab
                            Container(
                              width: 84,
                              height: 18,
                              decoration: const BoxDecoration(
                                color: MementoTheme.sage,
                                border: Border(
                                  top: BorderSide(
                                      color: MementoTheme.ink, width: 2),
                                  left: BorderSide(
                                      color: MementoTheme.ink, width: 2),
                                  right: BorderSide(
                                      color: MementoTheme.ink, width: 2),
                                ),
                              ),
                            ),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: MementoTheme.surface,
                                border: Border.all(
                                    color: MementoTheme.ink, width: 2),
                                boxShadow: MementoTheme.hardShadow,
                              ),
                              child: const Column(
                                children: [
                                  Icon(
                                    Icons.create_new_folder_outlined,
                                    size: 32,
                                    color: MementoTheme.leather,
                                  ),
                                  SizedBox(height: 10),
                                  Text(
                                    'NO INVESTIGATIONS YET',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: MementoTheme.monoFont,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      color: MementoTheme.navy,
                                    ),
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    'Tap to create your first case folder.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: MementoTheme.monoFont,
                                      fontSize: 11,
                                      color: MementoTheme.greyDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: projects.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 18,
                    childAspectRatio: 0.92,
                  ),
                  itemBuilder: (context, i) {
                    final project = projects[i];
                    return ManilaFolderCard(
                      project: project,
                      caseNumber: projects.length - i,
                      noteCount: repository.entriesForProject(project.id).length,
                      pinCount:
                          repository.connectionsForProject(project.id).length,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => CaseCanvasScreen(
                              repository: repository,
                              projectId: project.id,
                            ),
                          ),
                        );
                      },
                      onDelete: () => repository.deleteProject(project.id),
                      onToggleCloud: () => _toggleFolderCloud(context, project),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showCreateProjectDialog(BuildContext context) async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    var syncToCloud = FirebaseService.instance.isSignedInWithAccount;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.05,
        child: StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            titlePadding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
            contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            title: Row(
              children: [
                const Expanded(
                  child: Text(
                    'NEW CASE FOLDER',
                    style: TextStyle(
                      fontFamily: MementoTheme.monoFont,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: MementoTheme.navy,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => Navigator.pop(ctx, false),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.close, size: 18, color: MementoTheme.ink),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 4),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'FOLDER NAME *',
                      hintText: 'e.g. Harbor Pier 7',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'DESCRIPTION',
                      hintText: 'Short case summary',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: locCtrl,
                    decoration: const InputDecoration(
                      labelText: 'LOCATION (OPTIONAL)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: MementoTheme.sage,
                      border: Border.all(color: MementoTheme.ink, width: 1.5),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'STORE IN CLOUD',
                                style: TextStyle(
                                  fontFamily: MementoTheme.monoFont,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: MementoTheme.navy,
                                ),
                              ),
                              Text(
                                FirebaseService.instance.isSignedInWithAccount
                                    ? 'Syncs to your Google account'
                                    : 'Sign in from Menu for cloud sync',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: MementoTheme.greyDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: syncToCloud,
                          onChanged: (v) => setLocal(() => syncToCloud = v),
                        ),
                      ],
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
                child: const Text('CREATE'),
              ),
            ],
          ),
        ),
      ),
    );

    if (created == true && titleCtrl.text.trim().isNotEmpty) {
      final now = DateTime.now();
      final project = Project(
        id: 'proj-${const Uuid().v4().substring(0, 8)}',
        ownerId: repository.userId,
        title: titleCtrl.text.trim(),
        description: descCtrl.text.trim().isEmpty
            ? 'Field investigation folder.'
            : descCtrl.text.trim(),
        locationLabel:
            locCtrl.text.trim().isEmpty ? null : locCtrl.text.trim(),
        createdAt: now,
        updatedAt: now,
        syncToCloud: syncToCloud && FirebaseService.instance.isSignedInWithAccount,
      );
      await repository.saveProject(project);
      if (context.mounted) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CaseCanvasScreen(
              repository: repository,
              projectId: project.id,
            ),
          ),
        );
      }
    }
  }
}
