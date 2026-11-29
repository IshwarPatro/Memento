import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../firebase_options.dart';

class FirebaseService extends ChangeNotifier {
  FirebaseService._();

  static final FirebaseService instance = FirebaseService._();

  static const String defaultCloudModel = 'gemini-3.8-flash';

  /// Web OAuth 2.0 Client ID from google-services.json (client_type: 3)
  /// used by native Android Google Sign-In to mint a Firebase ID token
  /// without opening an external browser tab.
  static const String _googleServerClientId =
      '809244997013-1gspohtjh1ak5etj6t9be8oa40kstn47.apps.googleusercontent.com';

  /// Public ungated LiteRT-LM on-device model URL (no Hugging Face token needed;
  /// overridable via Firebase Remote Config `edge_model_url`).
  static const String defaultEdgeModelUrl =
      'https://huggingface.co/litert-community/Qwen2.5-0.5B-Instruct/resolve/main/Qwen2.5-0.5B-Instruct_multi-prefill-seq_q8_ekv1280.task';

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

      // Only activate App Check debug provider in debug builds so sideloaded
      // hackathon release APKs are never blocked by Play Integrity.
      if (!kIsWeb && kDebugMode) {
        try {
          await FirebaseAppCheck.instance.activate(
            androidProvider: AndroidProvider.debug,
            appleProvider: AppleProvider.debug,
          );
        } catch (e) {
          debugPrint('[Memento] App Check init skipped: $e');
        }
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
        await rc.setConfigSettings(RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval:
              kDebugMode ? Duration.zero : const Duration(hours: 1),
        ));
        await rc.setDefaults(const {
          'cloud_model_name': defaultCloudModel,
          'story_model_name': defaultCloudModel,
          'edge_model_url': defaultEdgeModelUrl,
        });
        await rc.fetchAndActivate();
        final fetched = rc.getString('cloud_model_name');
        if (fetched.isNotEmpty && fetched != 'gemini-2.5-flash') {
          _cloudModelName = fetched;
        }
        final fetchedEdge = rc.getString('edge_model_url');
        if (fetchedEdge.isNotEmpty && !fetchedEdge.contains('Gemma3-1B-IT')) {
          _edgeModelUrl = fetchedEdge;
        }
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
    if (kIsWeb) {
      await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
    } else {
      // Native Google Account Picker (no external browser redirect stuck issue)
      final googleSignIn = GoogleSignIn(
        scopes: const ['email'],
        serverClientId: _googleServerClientId,
      );
      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        throw StateError('Google sign-in cancelled.');
      }
      final googleAuth = await googleUser.authentication;
      if (googleAuth.idToken == null && googleAuth.accessToken == null) {
        throw StateError('Failed to obtain Google authentication token.');
      }
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
    }
    _userId = FirebaseAuth.instance.currentUser?.uid ?? _userId;
    notifyListeners();
  }

  Future<void> signOut() async {
    if (!_initialized) return;
    if (!kIsWeb) {
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
    }
    await FirebaseAuth.instance.signOut();
    _userId = 'local-researcher';
    notifyListeners();
  }
}
