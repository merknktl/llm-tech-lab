// Android: android/app/google-services.json | Web: Firebase Console (Web uygulaması)
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for ios - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macos - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  /// `android/app/google-services.json` ile aynı proje.
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCi66ANqSMG3WLujS3FZsT_X-aon5hMuHM',
    appId: '1:827306658792:android:f64b6b5fcb83f43ca8325d',
    messagingSenderId: '827306658792',
    projectId: 'gezicuzdani-90f60',
    storageBucket: 'gezicuzdani-90f60.firebasestorage.app',
  );

  /// Firebase Console → Web uygulaması (güncel firebaseConfig).
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAUdaa61O8BYU1320_PhuS_2ZCpHYrVd4c',
    appId: '1:827306658792:web:1fa37507e04eb634a8325d',
    messagingSenderId: '827306658792',
    projectId: 'gezicuzdani-90f60',
    authDomain: 'gezicuzdani-90f60.firebaseapp.com',
    storageBucket: 'gezicuzdani-90f60.firebasestorage.app',
    measurementId: 'G-ZD5KY29S0L',
  );
}
