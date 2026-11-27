import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase options for project `memento-hybrid-ai-2026`.
/// Web is pre-configured with your registered Memento Web app.
/// Run `flutterfire configure --project=memento-hybrid-ai-2026` to add
/// native iOS/Android/macOS app IDs automatically.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCiRpP09SudsT_USVEkZVo3XfFK-hWvXA4',
    appId: '1:809244997013:web:8bee4356da88ecbeacb29c',
    messagingSenderId: '809244997013',
    projectId: 'memento-hybrid-ai-2026',
    authDomain: 'memento-hybrid-ai-2026.firebaseapp.com',
    storageBucket: 'memento-hybrid-ai-2026.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCiRpP09SudsT_USVEkZVo3XfFK-hWvXA4',
    appId: '1:809244997013:android:a1e5fd80e60e4f5eacb29c',
    messagingSenderId: '809244997013',
    projectId: 'memento-hybrid-ai-2026',
    storageBucket: 'memento-hybrid-ai-2026.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCiRpP09SudsT_USVEkZVo3XfFK-hWvXA4',
    appId: '1:809244997013:ios:0000000000000000000000',
    messagingSenderId: '809244997013',
    projectId: 'memento-hybrid-ai-2026',
    storageBucket: 'memento-hybrid-ai-2026.firebasestorage.app',
    iosBundleId: 'com.memento.hybridai',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyCiRpP09SudsT_USVEkZVo3XfFK-hWvXA4',
    appId: '1:809244997013:ios:0000000000000000000000',
    messagingSenderId: '809244997013',
    projectId: 'memento-hybrid-ai-2026',
    storageBucket: 'memento-hybrid-ai-2026.firebasestorage.app',
    iosBundleId: 'com.memento.hybridai',
  );
}
