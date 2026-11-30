// File generated for Firebase project: trip-booking-platform-ddb2b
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
          'DefaultFirebaseOptions have not been configured for iOS - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macOS - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for Linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCof1O55C5jUH7F3vDbhl_il1GzVZbwrU4',
    appId: '1:1002881822424:web:c3e2c2d90a4024960531ad',
    messagingSenderId: '1002881822424',
    projectId: 'trip-booking-platform-ddb2b',
    authDomain: 'trip-booking-platform-ddb2b.firebaseapp.com',
    storageBucket: 'trip-booking-platform-ddb2b.firebasestorage.app',
    measurementId: 'G-NEBPET5D4S',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAm-OFw2nZJOjxanHG0fhybgNsQSjQzWPM',
    appId: '1:1002881822424:android:7d8a8d8afdf8d3870531ad',
    messagingSenderId: '1002881822424',
    projectId: 'trip-booking-platform-ddb2b',
    storageBucket: 'trip-booking-platform-ddb2b.firebasestorage.app',
  );

  static const FirebaseOptions windows = web;
}
