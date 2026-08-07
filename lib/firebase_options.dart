import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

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
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not configured for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBnHersxDmLr9hQjek8HaK7HZKl9njPWyo',
    appId: '1:985738277825:web:1c50852b905f385faa7540',
    messagingSenderId: '985738277825',
    projectId: 'flower-studio-37861',
    authDomain: 'flower-studio-37861.firebaseapp.com',
    storageBucket: 'flower-studio-37861.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBnHersxDmLr9hQjek8HaK7HZKl9njPWyo',
    appId: '1:985738277825:android:1c50852b905f385faa7540',
    messagingSenderId: '985738277825',
    projectId: 'flower-studio-37861',
    storageBucket: 'flower-studio-37861.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBnHersxDmLr9hQjek8HaK7HZKl9njPWyo',
    appId: '1:985738277825:ios:1c50852b905f385faa7540',
    messagingSenderId: '985738277825',
    projectId: 'flower-studio-37861',
    storageBucket: 'flower-studio-37861.firebasestorage.app',
    iosBundleId: 'com.flowerstudio.flower_studio',
  );
}
