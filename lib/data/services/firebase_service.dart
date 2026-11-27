import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

class FirebaseService extends ChangeNotifier {
  FirebaseService._();

  static final FirebaseService instance = FirebaseService._();

  static const String defaultCloudModel = 'gemini-2.5-flash';

  /// Public ungated Gemma LiteRT-LM model URL (can be overridden via Firebase Remote Config).
  static const String defaultEdgeModelUrl =
      'https://huggingface.co/litert-community/Gemma3-1B-IT/resolve/main/gemma3-1b-it-int4.task';

  bool _initialized = false;
  bool get isInitialized => _initialized;

  String _cloudModelName = defaultCloudModel;
  String get cloudModelName => _cloudModelName;

  String _edgeModelUrl = defaultEdgeModelUrl;
  String get edgeModelUrl => _edgeModelUrl;

  String _userId = 'local-researcher';
  String get userId => _userId;

  User? get currentUser => _initialized ? FirebaseAuth.instance.currentUser : null;
  bool get isSignedInWithAccount =>
      currentUser != null && !(currentUser!.isAnonymous);
  String get userDisplayLabel {
    final u = currentUser;
    if (u == null || u.isAnonymous) return 'LOCAL GUEST';
    return u.displayName?.isNotEmpty == true
        ? u.displayName!
        : (u.email ?? 'SIGNED IN');
  }

  FirebaseFirestore? get firestore =>
      _initialized ? FirebaseFirestore.instance : null;

  FirebaseStorage? get storage =>
      _initialized ? FirebaseStorage.instance : null;

  FirebaseAuth? get auth => _initialized ? FirebaseAuth.instance : null;

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _initialized = true;

      try {
        FirebaseFirestore.instance.settings = const Settings(
          persistenceEnabled: true,
        );
      } catch (_) {}

      try {
        if (!kIsWeb) {
          await FirebaseAppCheck.instance.activate(
            androidProvider: kDebugMode
                ? AndroidProvider.debug
                : AndroidProvider.playIntegrity,
            appleProvider: kDebugMode
                ? AppleProvider.debug
                : AppleProvider.appAttest,
          );
        }
      } catch (e) {
        debugPrint('[Memento] App Check init skipped: $e');
      }

      FirebaseAuth.instance.authStateChanges().listen((user) {
        _userId = user?.uid ?? 'local-researcher';
        notifyListeners();
      });

      final current = FirebaseAuth.instance.currentUser;
      if (current != null) {
        _userId = current.uid;
      }

      try {
        final rc = FirebaseRemoteConfig.instance;
        await rc.setDefaults(const {
          'cloud_model_name': defaultCloudModel,
          'story_model_name': defaultCloudModel,
          'edge_model_url': defaultEdgeModelUrl,
        });
        await rc.fetchAndActivate();
        final fetched = rc.getString('cloud_model_name');
        if (fetched.isNotEmpty) _cloudModelName = fetched;
        final fetchedEdge = rc.getString('edge_model_url');
        if (fetchedEdge.isNotEmpty) _edgeModelUrl = fetchedEdge;
      } catch (e) {
        debugPrint('[Memento] Remote Config using defaults: $e');
      }
      notifyListeners();
    } catch (e) {
      debugPrint('[Memento] Running in local offline mode: $e');
      _initialized = false;
    }
  }

  Future<void> signInWithGoogle() async {
    if (!_initialized) {
      throw StateError('Firebase is not initialized.');
    }
    final provider = GoogleAuthProvider();
    if (kIsWeb) {
      await FirebaseAuth.instance.signInWithPopup(provider);
    } else {
      await FirebaseAuth.instance.signInWithProvider(provider);
    }
    _userId = FirebaseAuth.instance.currentUser?.uid ?? _userId;
    notifyListeners();
  }

  Future<void> signOut() async {
    if (!_initialized) return;
    await FirebaseAuth.instance.signOut();
    _userId = 'local-researcher';
    notifyListeners();
  }
}
