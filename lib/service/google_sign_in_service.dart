import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class GoogleAuthService {
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  bool _initialized = false;

  GoogleSignInAccount? _currentUser;

  GoogleSignInAccount? get currentUser => _currentUser;
  // static const String _webClientId = 'YOUR_WEB_CLIENT_ID.apps.googleusercontent.com';
  static const String _webClientId = '216905133492-2v7eces9fah46bbdfqub9m8kjsge5peq.apps.googleusercontent.com';

  static const List<String> defaultScopes = ['email', 'profile'];
  Future<void> init() async {
    if (_initialized) return;

    /// Only Android needs serverClientId (when no google-services.json)
    final String? serverClientId = (!kIsWeb && Platform.isAndroid) ? _webClientId : null;

    await _googleSignIn.initialize(
      serverClientId: serverClientId,
    );
    _initialized = true;
  }


  Future<GoogleSignInAccount> signInWithGoogle() async {
    await init();

    try {
      final account = await _googleSignIn.authenticate(
        scopeHint: defaultScopes,
      );
      return account;
    } on GoogleSignInException catch (e,s) {
      if(kDebugMode){
        debugPrint("GoogleSignInException => ${googleErrorMessage(e)}");
        debugPrint("${e.code.name} – ${e.description}");
        debugPrintStack(stackTrace: s);
      }
      throw Exception(
        'Google Sign-In failed: ${e.code.name} – ${e.description}',
      );
    }
  }

  Future<GoogleSignInAccount?> silentSignIn() async {
    await init();

    final result = _googleSignIn.attemptLightweightAuthentication();
    if (result is Future<GoogleSignInAccount?>) {
      return await result;
    }
    return result as GoogleSignInAccount?;
  }

  GoogleSignInAuthentication getTokens(GoogleSignInAccount account) {
    return account.authentication;
  }

  Future<String?> getAccessToken(List<String> scopes) async {
    await init();

    final authClient = _googleSignIn.authorizationClient;
    var auth = await authClient.authorizationForScopes(scopes);
    auth ??= await authClient.authorizeScopes(scopes);
    return auth.accessToken;
  }


  Future<void> signOut() async {
    await _googleSignIn.signOut();
    _currentUser = null;
  }

  // Future<UserCredential> signInWithFirebase() async {
  //   await init();
  //
  //   final googleUser = await _googleSignIn.authenticate(
  //     scopeHint: ['email'],
  //   );
  //   final googleAuth = googleUser.authentication;
  //   final credential = GoogleAuthProvider.credential(
  //     idToken: googleAuth.idToken,
  //     accessToken: googleAuth.accessToken,
  //   );
  //   return FirebaseAuth.instance.signInWithCredential(credential);
  // }
  String googleErrorMessage(GoogleSignInException e) {
    switch (e.code.name) {
      case 'canceled':
        return 'Sign-in cancelled';
      case 'uiUnavailable':
        return 'Google services unavailable';
      case 'clientConfigurationError':
        return 'App configuration error';
      default:
        return 'Something went wrong';
    }
  }
}
