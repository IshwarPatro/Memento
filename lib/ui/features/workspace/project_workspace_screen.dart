import 'package:flutter/material.dart';

import '../../../data/repositories/memento_repository.dart';
import '../../core/theme.dart';
import '../capture/capture_tab.dart';
import '../connections/connections_tab.dart';
import '../research/research_tab.dart';
import '../story/story_builder_tab.dart';
import '../timeline/timeline_tab.dart';

class ProjectWorkspaceScreen extends StatefulWidget {
  const ProjectWorkspaceScreen({
    super.key,
    required this.repository,
    required this.projectId,
  });

  final MementoRepository repository;
  final String projectId;

  @override
  State<ProjectWorkspaceScreen> createState() => _ProjectWorkspaceScreenState();
}

class _ProjectWorkspaceScreenState extends State<ProjectWorkspaceScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final project = widget.repository.projectById(widget.projectId);
        if (project == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Investigation')),
            body: const Center(child: Text('Investigation not found.')),
          );
        }

        final entries = widget.repository.entriesForProject(project.id);
        final connections = widget.repository.connectionsForProject(project.id);

        final pages = [
          TimelineTab(
            repository: widget.repository,
            project: project,
            entries: entries,
          ),
          CaptureTab(
            repository: widget.repository,
            project: project,
            onSaved: () => setState(() => _selectedIndex = 0),
          ),
          ConnectionsTab(
            repository: widget.repository,
            project: project,
            entries: entries,
            connections: connections,
          ),
          ResearchTab(
            repository: widget.repository,
            project: project,
            entries: entries,
            connections: connections,
          ),
          StoryBuilderTab(
            repository: widget.repository,
            project: project,
            entries: entries,
            connections: connections,
          ),
        ];

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  project.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${entries.length} entries · ${connections.length} connections',
                  style: const TextStyle(
                    fontSize: 11,
                    color: MementoTheme.sage,
                  ),
                ),
              ],
            ),
          ),
          body: IndexedStack(
            index: _selectedIndex,
            children: pages,
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: MementoTheme.ink, width: 2)),
            ),
            child: NavigationBar(
              backgroundColor: MementoTheme.sage,
              indicatorColor: MementoTheme.navy,
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.timeline_outlined),
                  selectedIcon:
                      Icon(Icons.timeline, color: MementoTheme.parchment),
                  label: 'Timeline',
                ),
                NavigationDestination(
                  icon: Icon(Icons.add_circle_outline),
                  selectedIcon:
                      Icon(Icons.add_circle, color: MementoTheme.parchment),
                  label: 'Capture',
                ),
                NavigationDestination(
                  icon: Icon(Icons.account_tree_outlined),
                  selectedIcon:
                      Icon(Icons.account_tree, color: MementoTheme.parchment),
                  label: 'Links',
                ),
                NavigationDestination(
                  icon: Icon(Icons.smart_toy_outlined),
                  selectedIcon:
                      Icon(Icons.smart_toy, color: MementoTheme.parchment),
                  label: 'Research',
                ),
                NavigationDestination(
                  icon: Icon(Icons.menu_book_outlined),
                  selectedIcon:
                      Icon(Icons.menu_book, color: MementoTheme.parchment),
                  label: 'Story',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
