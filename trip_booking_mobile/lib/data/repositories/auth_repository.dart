import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../firebase_options.dart';

class AuthRepository {
  /// Web OAuth Client ID (client_type 3 from google-services.json) used as
  /// `serverClientId` for Android Google Sign-In (google_sign_in v7+).
  static const String googleServerClientId =
      '1002881822424-ajolh4upn89l7v6bvtauphrdaonfkjn1.apps.googleusercontent.com';

  static const String _usersCollection = 'users';

  bool _googleSignInInitialized = false;
  String? _cachedUid;
  Map<String, dynamic> _cachedProfile = const {};

  bool get _isFirebaseAvailable => Firebase.apps.isNotEmpty;

  FirebaseAuth? get _auth =>
      _isFirebaseAvailable ? FirebaseAuth.instance : null;

  FirebaseFirestore? get _firestore =>
      _isFirebaseAvailable ? FirebaseFirestore.instance : null;

  User? get currentUser => _auth?.currentUser;
  bool get isAuthenticated => currentUser != null;
  Stream<User?>? get authStateChanges => _auth?.authStateChanges();

  /// Ensures Firebase is initialized before performing auth operations and
  /// surfaces the real underlying cause if initialization fails.
  Future<FirebaseAuth> _requireAuth() async {
    if (Firebase.apps.isEmpty) {
      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      } catch (e) {
        final msg = e.toString();
        if (msg.contains('MissingPluginException') ||
            msg.contains('channel-error')) {
          throw Exception(
            'Firebase native plugins are not loaded in the running binary yet. Stop the app completely and run a fresh "flutter run" (Hot Reload / Hot Restart cannot load newly added Firebase plugins).',
          );
        }
        throw Exception('Firebase initialization failed: $msg');
      }
    }
    return FirebaseAuth.instance;
  }

  Future<void> _ensureGoogleSignInInitialized() async {
    if (_googleSignInInitialized || kIsWeb) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: googleServerClientId,
    );
    _googleSignInInitialized = true;
  }

  /// Load extra profile metadata (name, phone, photoUrl, role) from Firestore `users`.
  /// Supports both `users/{uid}` and Auto-ID docs with matching `uid` field.
  Future<void> refreshProfile() async {
    final user = currentUser;
    if (user == null) {
      _cachedUid = null;
      _cachedProfile = const {};
      return;
    }

    if (_firestore == null) return;
    try {
      final doc =
          await _firestore!.collection(_usersCollection).doc(user.uid).get();
      if (doc.exists && doc.data() != null) {
        _cachedUid = user.uid;
        _cachedProfile = Map<String, dynamic>.from(doc.data()!);
        return;
      }

      final byUid = await _firestore!
          .collection(_usersCollection)
          .where('uid', isEqualTo: user.uid)
          .limit(1)
          .get();
      if (byUid.docs.isNotEmpty) {
        _cachedUid = user.uid;
        _cachedProfile = Map<String, dynamic>.from(byUid.docs.first.data());
        return;
      }

      _cachedUid = user.uid;
      _cachedProfile = const {};
    } catch (e) {
      debugPrint('[AuthRepository] refreshProfile warning: $e');
    }
  }

  static bool hasAdminRole(Map<String, dynamic>? data) {
    if (data == null) return false;
    return data['role']?.toString().trim().toLowerCase() == 'admin';
  }

  /// Checks Cloud Firestore `users` collection to verify whether the current
  /// Firebase Auth user has `role == 'admin'`.
  ///
  /// Works whether the admin doc uses the Auth UID as Document ID (`users/{uid}`)
  /// or an Auto-ID document with `uid` / `email` fields.
  Future<bool> isCurrentUserAdmin() async {
    final user = currentUser;
    final db = _firestore;
    if (user == null || db == null) return false;

    // 1. Direct lookup: users/{uid}
    final directDoc =
        await db.collection(_usersCollection).doc(user.uid).get();
    if (directDoc.exists && hasAdminRole(directDoc.data())) {
      _cachedUid = user.uid;
      _cachedProfile = Map<String, dynamic>.from(directDoc.data()!);
      return true;
    }

    // 2. Lookup by `uid` field (Auto-ID documents created manually in Console)
    final byUid = await db
        .collection(_usersCollection)
        .where('uid', isEqualTo: user.uid)
        .limit(5)
        .get();
    for (final doc in byUid.docs) {
      if (hasAdminRole(doc.data())) {
        _cachedUid = user.uid;
        _cachedProfile = Map<String, dynamic>.from(doc.data());
        return true;
      }
    }

    // 3. Fallback lookup by `email` field
    final email = user.email?.trim();
    if (email != null && email.isNotEmpty) {
      final byEmail = await db
          .collection(_usersCollection)
          .where('email', isEqualTo: email)
          .limit(5)
          .get();
      for (final doc in byEmail.docs) {
        if (hasAdminRole(doc.data())) {
          _cachedUid = user.uid;
          _cachedProfile = Map<String, dynamic>.from(doc.data());
          return true;
        }
      }
    }

    return false;
  }

  /// Admin Portal Sign-In: authenticates with Firebase Email/Password and
  /// verifies `role == 'admin'` in Cloud Firestore's `users` collection.
  /// Signs out immediately if the user is not an admin.
  Future<UserCredential> signInAdmin({
    required String email,
    required String password,
  }) async {
    final credential = await signIn(email: email, password: password);

    final isAdmin = await isCurrentUserAdmin();
    if (!isAdmin) {
      await signOut();
      throw Exception(
        'Access denied: This account does not have admin privileges (role: "admin" not found in Firestore users).',
      );
    }

    return credential;
  }

  Future<void> _upsertUserDocument({
    required User user,
    String? name,
    String? phone,
    String? provider,
  }) async {
    if (_firestore == null) return;
    try {
      final data = <String, dynamic>{
        'uid': user.uid,
        'email': user.email ?? '',
        'updated_at': FieldValue.serverTimestamp(),
      };
      if (name != null && name.trim().isNotEmpty) {
        data['name'] = name.trim();
      } else if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
        data['name'] = user.displayName!.trim();
      }
      if (phone != null) {
        data['phone'] = phone.trim();
      }
      if (user.photoURL != null && user.photoURL!.isNotEmpty) {
        data['photo_url'] = user.photoURL;
      }
      if (provider != null) {
        data['provider'] = provider;
      }

      await _firestore!
          .collection(_usersCollection)
          .doc(user.uid)
          .set(data, SetOptions(merge: true));

      final merged = Map<String, dynamic>.from(
        _cachedUid == user.uid ? _cachedProfile : const <String, dynamic>{},
      );
      merged.addAll({
        if (data['name'] != null) 'name': data['name'],
        if (data['email'] != null) 'email': data['email'],
        if (data['phone'] != null) 'phone': data['phone'],
        if (data['photo_url'] != null) 'photo_url': data['photo_url'],
        if (data['provider'] != null) 'provider': data['provider'],
      });
      _cachedUid = user.uid;
      _cachedProfile = merged;
    } catch (e) {
      debugPrint('[AuthRepository] _upsertUserDocument warning: $e');
    }
  }

  /// Sign up with Email and Password via Firebase Authentication
  Future<UserCredential> signUp({
    required String email,
    required String password,
    required String name,
    required String phone,
  }) async {
    final auth = await _requireAuth();

    final credential = await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;
    if (user != null) {
      if (name.trim().isNotEmpty) {
        await user.updateDisplayName(name.trim());
        await user.reload();
      }
      await _upsertUserDocument(
        user: auth.currentUser ?? user,
        name: name.trim(),
        phone: phone.trim(),
        provider: 'password',
      );
    }

    return credential;
  }

  /// Sign in with Email and Password via Firebase Authentication
  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    final auth = await _requireAuth();

    final credential = await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await refreshProfile();
    return credential;
  }

  /// Sign in or Sign up with Google via Firebase Authentication.
  ///
  /// Returns `null` if the user cancels the Google account picker / popup.
  Future<UserCredential?> signInWithGoogle() async {
    final auth = await _requireAuth();

    UserCredential credential;

    if (kIsWeb) {
      try {
        final provider = GoogleAuthProvider()
          ..addScope('email')
          ..addScope('profile')
          ..setCustomParameters({'prompt': 'select_account'});
        credential = await auth.signInWithPopup(provider);
      } on FirebaseAuthException catch (e) {
        if (e.code == 'popup-closed-by-user' ||
            e.code == 'cancelled-popup-request') {
          return null;
        }
        rethrow;
      }
    } else if (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      await _ensureGoogleSignInInitialized();
      GoogleSignInAccount googleUser;
      try {
        googleUser = await GoogleSignIn.instance.authenticate();
      } on GoogleSignInException catch (e) {
        if (e.code == GoogleSignInExceptionCode.canceled) {
          return null;
        }
        rethrow;
      }

      final idToken = googleUser.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw Exception(
          'Google Sign-In did not return an ID token. Make sure Google Sign-In is enabled in Firebase Console.',
        );
      }

      final oauthCredential = GoogleAuthProvider.credential(idToken: idToken);
      credential = await auth.signInWithCredential(oauthCredential);
    } else {
      throw Exception(
        'Google Sign-In is supported on Android, iOS, and Web. On desktop, please sign in using Email & Password.',
      );
    }

    final user = credential.user;
    if (user != null) {
      await refreshProfile();
      await _upsertUserDocument(
        user: user,
        name: user.displayName,
        provider: 'google',
      );
    }

    return credential;
  }

  /// Send a Firebase password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    final auth = await _requireAuth();
    await auth.sendPasswordResetEmail(email: email.trim());
  }

  /// Sign Out from Firebase Auth (and Google Sign-In session on mobile)
  Future<void> signOut() async {
    if (!kIsWeb && _googleSignInInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (e) {
        debugPrint('[AuthRepository] GoogleSignIn signOut warning: $e');
      }
    }
    if (_auth != null) {
      await _auth!.signOut();
    }
    _cachedUid = null;
    _cachedProfile = const {};
  }

  /// Update user profile data (name, phone, photo URL)
  Future<void> updateProfile({
    String? name,
    String? phone,
    String? photoUrl,
  }) async {
    final user = currentUser;
    if (_auth == null || user == null) {
      throw Exception('No active user session to update.');
    }

    if (name != null && name.trim().isNotEmpty) {
      await user.updateDisplayName(name.trim());
      await user.reload();
    }

    if (photoUrl != null && photoUrl.trim().isNotEmpty) {
      await user.updatePhotoURL(photoUrl.trim());
      await user.reload();
    }

    await _upsertUserDocument(
      user: _auth!.currentUser ?? user,
      name: name,
      phone: phone,
    );
  }

  /// Get Current User Profile Data
  Map<String, dynamic> getUserProfile() {
    final user = currentUser;
    if (user == null) {
      return {
        'uid': '',
        'name': 'Guest User',
        'email': '',
        'phone': '',
        'photoUrl': '',
      };
    }

    final cached = _cachedUid == user.uid ? _cachedProfile : const <String, dynamic>{};
    final cachedName = cached['name']?.toString().trim() ?? '';
    final cachedPhone = cached['phone']?.toString().trim() ?? '';
    final cachedPhoto = cached['photo_url']?.toString().trim() ?? '';

    final displayName = user.displayName?.trim() ?? '';
    final resolvedName = cachedName.isNotEmpty
        ? cachedName
        : (displayName.isNotEmpty
            ? displayName
            : (user.email?.split('@').first ?? 'User'));

    final resolvedPhone = cachedPhone.isNotEmpty
        ? cachedPhone
        : (user.phoneNumber?.trim() ?? '');

    final resolvedPhoto = (user.photoURL != null && user.photoURL!.isNotEmpty)
        ? user.photoURL!
        : cachedPhoto;

    return {
      'uid': user.uid,
      'name': resolvedName,
      'email': user.email ?? '',
      'phone': resolvedPhone,
      'photoUrl': resolvedPhoto,
    };
  }
}
