// File generated from google-services.json for project: wholesale-app-2cba9
// Package: com.george.wholesale

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAkjdDsiQH8ZT7a6rBHdyhtjdk1RPqijQc',
    appId: '1:69085913773:android:98faecce2852e755659c24',
    messagingSenderId: '69085913773',
    projectId: 'wholesale-app-2cba9',
    storageBucket: 'wholesale-app-2cba9.firebasestorage.app',
  );

  // iOS not configured yet — uses Android values as fallback
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAkjdDsiQH8ZT7a6rBHdyhtjdk1RPqijQc',
    appId: '1:69085913773:android:98faecce2852e755659c24',
    messagingSenderId: '69085913773',
    projectId: 'wholesale-app-2cba9',
    storageBucket: 'wholesale-app-2cba9.firebasestorage.app',
    iosBundleId: 'com.george.wholesale',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAkjdDsiQH8ZT7a6rBHdyhtjdk1RPqijQc',
    appId: '1:69085913773:android:98faecce2852e755659c24',
    messagingSenderId: '69085913773',
    projectId: 'wholesale-app-2cba9',
    storageBucket: 'wholesale-app-2cba9.firebasestorage.app',
    authDomain: 'wholesale-app-2cba9.firebaseapp.com',
  );
}
