import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/memento_models.dart';
import '../seed/sample_investigation.dart';
import '../services/ai_service.dart';
import '../services/edge_ai_service.dart';
import '../services/firebase_service.dart';

class MementoRepository extends ChangeNotifier {
  MementoRepository() {
    ai = MementoAIService(onJobLogged: _recordAIJob);
  }

  static const _projectsKey = 'memento_projects_v1';
  static const _entriesKey = 'memento_entries_v1';
  static const _connectionsKey = 'memento_connections_v1';
  static const _storiesKey = 'memento_stories_v1';

  late final MementoAIService ai;

  bool _isReady = false;
  bool get isReady => _isReady;

  List<Project> _projects = [];
  List<FieldEntry> _entries = [];
  List<EvidenceConnection> _connections = [];
  List<StoryDocument> _stories = [];
  final List<AIJobLog> _aiJobs = [];

  List<Project> get projects => List.unmodifiable(_projects);
  List<AIJobLog> get recentJobs => List.unmodifiable(_aiJobs);

  String get userId => FirebaseService.instance.userId;
  bool get isFirebaseReady => FirebaseService.instance.isInitialized;
  String get cloudModelName => FirebaseService.instance.cloudModelName;

  int get pendingSyncCount => _entries
      .where((e) =>
          e.uploadStatus == UploadStatus.pending ||
          e.uploadStatus == UploadStatus.failed)
      .length;

  List<FieldEntry> entriesForProject(String projectId) {
    final list = _entries.where((e) => e.projectId == projectId).toList();
    list.sort((a, b) => b.capturedAt.compareTo(a.capturedAt));
    return list;
  }

  List<EvidenceConnection> connectionsForProject(String projectId) =>
      _connections.where((c) => c.projectId == projectId).toList();

  List<StoryDocument> storiesForProject(String projectId) {
    final list = _stories.where((s) => s.projectId == projectId).toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  Project? projectById(String id) {
    for (final p in _projects) {
      if (p.id == id) return p;
    }
    return null;
  }

  void _recordAIJob(AIJobLog job) {
    _aiJobs.insert(0, job);
    if (_aiJobs.length > 30) {
      _aiJobs.removeLast();
    }
    notifyListeners();
  }

  Future<void> initialize() async {
    await FirebaseService.instance.initialize();
    await EdgeAIService.instance.initialize();
    await _loadFromLocal();
    // Remove any previously auto-seeded demo dossier so the workspace starts clean.
    if (_projects.any((p) => p.isSample)) {
      _projects.removeWhere((p) => p.isSample);
      _entries.removeWhere((e) => e.projectId == sampleProjectId);
      _connections.removeWhere((c) => c.projectId == sampleProjectId);
      await _persistLocal();
    }
    _isReady = true;
    notifyListeners();
  }

  Future<void> _loadFromLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final pRaw = prefs.getString(_projectsKey);
    final eRaw = prefs.getString(_entriesKey);
    final cRaw = prefs.getString(_connectionsKey);
    final sRaw = prefs.getString(_storiesKey);

    if (pRaw != null) {
      _projects = (jsonDecode(pRaw) as List)
          .map((e) => Project.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (eRaw != null) {
      _entries = (jsonDecode(eRaw) as List)
          .map((e) => FieldEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (cRaw != null) {
      _connections = (jsonDecode(cRaw) as List)
          .map((e) => EvidenceConnection.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (sRaw != null) {
      _stories = (jsonDecode(sRaw) as List)
          .map((e) => StoryDocument.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
  }

  Future<void> _persistLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _projectsKey,
      jsonEncode(_projects.map((p) => p.toJson()).toList()),
    );
    await prefs.setString(
      _entriesKey,
      jsonEncode(_entries.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      _connectionsKey,
      jsonEncode(_connections.map((c) => c.toJson()).toList()),
    );
    await prefs.setString(
      _storiesKey,
      jsonEncode(_stories.map((s) => s.toJson()).toList()),
    );
  }

  Future<void> resetSampleInvestigation() async {
    final seed = buildSampleInvestigation(userId);
    _projects.removeWhere((p) => p.id == sampleProjectId);
    _entries.removeWhere((e) => e.projectId == sampleProjectId);
    _connections.removeWhere((c) => c.projectId == sampleProjectId);
    _projects.insert(0, seed.project);
    _entries.addAll(seed.entries);
    _connections.addAll(seed.connections);
    await _persistLocal();
    notifyListeners();
  }

  Future<void> saveProject(Project project) async {
    final idx = _projects.indexWhere((p) => p.id == project.id);
    if (idx >= 0) {
      _projects[idx] = project;
    } else {
      _projects.insert(0, project);
    }
    await _persistLocal();
    notifyListeners();

    final fs = FirebaseService.instance.firestore;
    if (fs != null &&
        project.syncToCloud &&
        FirebaseService.instance.isSignedInWithAccount) {
      try {
        await fs
            .collection('projects')
            .doc(project.id)
            .set(project.toJson(), SetOptions(merge: true));
      } catch (e) {
        debugPrint('[Memento] Firestore project sync deferred: $e');
      }
    }
  }

  Future<void> deleteProject(String projectId) async {
    _projects.removeWhere((p) => p.id == projectId);
    _entries.removeWhere((e) => e.projectId == projectId);
    _connections.removeWhere((c) => c.projectId == projectId);
    _stories.removeWhere((s) => s.projectId == projectId);
    await _persistLocal();
    notifyListeners();

    final fs = FirebaseService.instance.firestore;
    if (fs != null) {
      try {
        await fs.collection('projects').doc(projectId).delete();
      } catch (_) {}
    }
  }

  Future<FieldEntry> saveEntry(
    FieldEntry entry, {
    Uint8List? mediaBytes,
    String? fileName,
  }) async {
    var current = entry;
    final idx = _entries.indexWhere((e) => e.id == current.id);
    if (idx >= 0) {
      _entries[idx] = current;
    } else {
      _entries.insert(0, current);
    }

    // Touch parent project updatedAt
    final pIdx = _projects.indexWhere((p) => p.id == current.projectId);
    if (pIdx >= 0) {
      _projects[pIdx] = _projects[pIdx].copyWith(updatedAt: DateTime.now());
    }

    await _persistLocal();
    notifyListeners();

    // Sync media to Firebase Storage + metadata to Firestore only if folder has Cloud Sync ON.
    final fs = FirebaseService.instance.firestore;
    final st = FirebaseService.instance.storage;
    final parentProject = projectById(current.projectId);
    final shouldSync = fs != null &&
        (parentProject?.syncToCloud ?? false) &&
        FirebaseService.instance.isSignedInWithAccount;

    if (shouldSync) {
      try {
        if (mediaBytes != null && st != null && current.mediaUrl == null) {
          final safeName =
              (fileName ?? '${current.id}.jpg').replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
          final path =
              'users/${current.ownerId}/projects/${current.projectId}/entries/${current.id}/$safeName';
          final ref = st.ref(path);
          await ref.putData(
            mediaBytes,
            SettableMetadata(contentType: current.mediaMimeType ?? 'image/jpeg'),
          );
          final url = await ref.getDownloadURL();
          current = current.copyWith(
            mediaUrl: url,
            storagePath: path,
          );
        }
        current = current.copyWith(uploadStatus: UploadStatus.synced);
        await fs
            .collection('entries')
            .doc(current.id)
            .set(current.toJson(), SetOptions(merge: true));
      } catch (e) {
        debugPrint('[Memento] Entry sync queued offline: $e');
        current = current.copyWith(uploadStatus: UploadStatus.pending);
      }

      final updatedIdx = _entries.indexWhere((e) => e.id == current.id);
      if (updatedIdx >= 0) _entries[updatedIdx] = current;
      await _persistLocal();
      notifyListeners();
    }

    return current;
  }

  Future<void> deleteEntry(String entryId) async {
    _entries.removeWhere((e) => e.id == entryId);
    _connections.removeWhere(
      (c) => c.sourceEntryId == entryId || c.targetEntryId == entryId,
    );
    await _persistLocal();
    notifyListeners();

    final fs = FirebaseService.instance.firestore;
    if (fs != null) {
      try {
        await fs.collection('entries').doc(entryId).delete();
      } catch (_) {}
    }
  }

  Future<void> saveConnection(EvidenceConnection conn) async {
    final idx = _connections.indexWhere((c) => c.id == conn.id);
    if (idx >= 0) {
      _connections[idx] = conn;
    } else {
      _connections.insert(0, conn);
    }
    await _persistLocal();
    notifyListeners();

    final fs = FirebaseService.instance.firestore;
    if (fs != null) {
      try {
        await fs
            .collection('connections')
            .doc(conn.id)
            .set(conn.toJson(), SetOptions(merge: true));
      } catch (_) {}
    }
  }

  Future<void> deleteConnection(String id) async {
    _connections.removeWhere((c) => c.id == id);
    await _persistLocal();
    notifyListeners();

    final fs = FirebaseService.instance.firestore;
    if (fs != null) {
      try {
        await fs.collection('connections').doc(id).delete();
      } catch (_) {}
    }
  }

  Future<void> saveStory(StoryDocument story) async {
    final idx = _stories.indexWhere((s) => s.id == story.id);
    if (idx >= 0) {
      _stories[idx] = story;
    } else {
      _stories.insert(0, story);
    }
    await _persistLocal();
    notifyListeners();

    final fs = FirebaseService.instance.firestore;
    if (fs != null) {
      try {
        await fs
            .collection('stories')
            .doc(story.id)
            .set(story.toJson(), SetOptions(merge: true));
      } catch (_) {}
    }
  }
}
