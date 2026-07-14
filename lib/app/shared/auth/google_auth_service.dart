import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../config/google_sign_in_config.dart';

/// User closed the Google account picker or dismissed the flow.
class GoogleSignInUserCancelled implements Exception {
  GoogleSignInUserCancelled({this.description});

  final String? description;

  bool get isAccountReauthFailed =>
      (description ?? '').toLowerCase().contains('account reauth failed');
}

class GoogleBackendAuthPayload {
  const GoogleBackendAuthPayload({
    required this.idToken,
    required this.email,
    required this.displayName,
  });

  final String idToken;
  final String email;
  final String? displayName;
}

class GoogleAuthService {
  GoogleAuthService._();

  static final GoogleAuthService instance = GoogleAuthService._();

  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    if (kDebugMode) {
      debugPrint(
        '[GoogleAuthService] initialize start '
        'serverClientId=${GoogleSignInConfig.serverClientId}',
      );
    }
    await GoogleSignIn.instance.initialize(
      serverClientId: GoogleSignInConfig.serverClientId,
    );
    _initialized = true;
    if (kDebugMode) {
      debugPrint('[GoogleAuthService] initialize done');
    }
  }

  /// Signs in with Google and links the account to [FirebaseAuth].
  Future<UserCredential> signInWithGoogle() async {
    await _ensureInitialized();
    try {
      if (kDebugMode) {
        debugPrint('[GoogleAuthService] authenticate start');
      }
      final GoogleSignInAccount account = await GoogleSignIn.instance
          .authenticate(scopeHint: const ['email', 'profile']);
      if (kDebugMode) {
        debugPrint(
          '[GoogleAuthService] authenticate done '
          'email=${account.email} displayName=${account.displayName}',
        );
      }
      if (kDebugMode) {
        debugPrint('[GoogleAuthService] fetch account authentication start');
      }
      final GoogleSignInAuthentication auth = account.authentication;
      if (kDebugMode) {
        final tokenLength = auth.idToken?.length ?? 0;
        debugPrint(
          '[GoogleAuthService] fetch account authentication done '
          'idTokenLength=$tokenLength',
        );
      }
      final credential = GoogleAuthProvider.credential(
        idToken: auth.idToken,
      );
      if (kDebugMode) {
        debugPrint('[GoogleAuthService] Firebase signInWithCredential start');
      }
      final userCredential = await FirebaseAuth.instance
          .signInWithCredential(credential)
          .timeout(const Duration(seconds: 20));
      if (kDebugMode) {
        debugPrint(
          '[GoogleAuthService] Firebase signInWithCredential done '
          'uid=${userCredential.user?.uid} '
          'email=${userCredential.user?.email}',
        );
      }
      return userCredential;
    } on TimeoutException {
      if (kDebugMode) {
        debugPrint(
          '[GoogleAuthService] Firebase signInWithCredential timed out',
        );
      }
      throw FirebaseAuthException(
        code: 'firebase-signin-timeout',
        message:
            'Firebase sign-in timed out. Check Firebase Auth Google provider and network.',
      );
    } on GoogleSignInException catch (e) {
      if (kDebugMode) {
        debugPrint(
          '[GoogleAuthService] GoogleSignInException '
          'code=${e.code} description=${e.description} details=${e.details}',
        );
      }
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw GoogleSignInUserCancelled(description: e.description);
      }
      rethrow;
    }
  }

  /// Signs in with Google and returns token/profile for backend auth exchange.
  Future<GoogleBackendAuthPayload> signInForBackend() async {
    await _ensureInitialized();
    try {
      if (kDebugMode) {
        debugPrint('[GoogleAuthService] authenticate (backend) start');
      }
      final GoogleSignInAccount account = await GoogleSignIn.instance
          .authenticate(scopeHint: const ['email', 'profile']);
      if (kDebugMode) {
        debugPrint(
          '[GoogleAuthService] authenticate (backend) done '
          'email=${account.email} displayName=${account.displayName}',
        );
      }
      final GoogleSignInAuthentication auth = account.authentication;
      final idToken = auth.idToken?.trim() ?? '';
      if (idToken.isEmpty) {
        throw FirebaseAuthException(
          code: 'missing-id-token',
          message: 'Google sign-in did not return an id token.',
        );
      }
      return GoogleBackendAuthPayload(
        idToken: idToken,
        email: account.email.trim(),
        displayName: account.displayName?.trim(),
      );
    } on GoogleSignInException catch (e) {
      if (kDebugMode) {
        debugPrint(
          '[GoogleAuthService] GoogleSignInException '
          'code=${e.code} description=${e.description} details=${e.details}',
        );
      }
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw GoogleSignInUserCancelled(description: e.description);
      }
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _ensureInitialized();
    await Future.wait<void>([
      FirebaseAuth.instance.signOut(),
      GoogleSignIn.instance.signOut(),
    ]);
  }



Future<void> signInWithApple() async {
  try {
    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
    );

    debugPrint('User ID: ${credential.userIdentifier}');
    debugPrint('Email: ${credential.email}');
    debugPrint('Given Name: ${credential.givenName}');
    debugPrint('Family Name: ${credential.familyName}');
    debugPrint('Identity Token: ${credential.identityToken}');
    debugPrint('Authorization Code: ${credential.authorizationCode}');

    // Send token to backend here
  } catch (e) {
    debugPrint('Apple Sign In Error: $e');
  }
}
}
