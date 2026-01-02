import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Service class for handling Google Sign-In authentication.
///
/// This service provides a centralized way to manage Google authentication
/// across different platforms (Web, Android, iOS) using the google_sign_in package.
///
/// Example usage:
/// ```dart
/// final authService = GoogleSignInService();
/// await authService.init();
/// final account = await authService.signInWithGoogle();
/// ```
class GoogleSignInService {
  // ========== Constants ==========

  /// OAuth 2.0 Web Client ID - Required for Android when not using google-services.json
  /// Replace with your actual Web Client ID from Google Cloud Console
  static const String _webClientId =
      '216905133492-2v7eces9fah46bbdfqub9m8kjsge5peq.apps.googleusercontent.com';

  /// Default OAuth scopes requested during sign-in
  static const List<String> defaultScopes = ['email', 'profile'];

  // ========== Private Fields ==========

  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  bool _initialized = false;
  GoogleSignInAccount? _currentUser;

  // ========== Getters ==========

  /// Returns the currently signed-in Google account, or null if not signed in
  GoogleSignInAccount? get currentUser => _currentUser;

  /// Returns whether the service has been initialized
  bool get isInitialized => _initialized;
  // ========== Initialization ==========

  /// Initializes the Google Sign-In SDK.
  ///
  /// This method is idempotent - calling it multiple times has no effect.
  /// Platform-specific configuration:
  /// - Android: Uses [_webClientId] as serverClientId (when google-services.json is not available)
  /// - iOS/Web: No serverClientId needed
  ///
  /// Should be called before any authentication operations.
  Future<void> init() async {
    if (_initialized) return;

    final String? serverClientId = _getServerClientId();

    await _googleSignIn.initialize(serverClientId: serverClientId);

    _initialized = true;
  }

  /// Returns the appropriate server client ID based on the platform
  String? _getServerClientId() {
    // Only Android needs serverClientId when not using google-services.json
    if (!kIsWeb && Platform.isAndroid) {
      return _webClientId;
    }
    return null;
  }

  // ========== Authentication Methods ==========

  /// Initiates an interactive Google Sign-In flow.
  ///
  /// This method:
  /// 1. Ensures the SDK is initialized
  /// 2. Presents the Google Sign-In UI to the user
  /// 3. Requests the default scopes (email, profile)
  /// 4. Returns the authenticated account
  ///
  /// Throws an [Exception] if sign-in fails.
  ///
  /// Example:
  /// ```dart
  /// try {
  ///   final account = await authService.signInWithGoogle();
  ///   print('Signed in as: ${account.email}');
  /// } catch (e) {
  ///   print('Sign-in failed: $e');
  /// }
  /// ```
  Future<GoogleSignInAccount> signInWithGoogle() async {
    await init();

    try {
      final account = await _googleSignIn.authenticate(
        scopeHint: defaultScopes,
      );
      _currentUser = account;
      return account;
    } on GoogleSignInException catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('Google Sign-In Error: ${e.code.name} – ${e.description}');
        debugPrintStack(stackTrace: stackTrace);
      }
      throw Exception('Google Sign-In failed: ${googleErrorMessage(e)}');
    }
  }

  /// Attempts to sign in silently without showing UI.
  ///
  /// This is useful for:
  /// - Restoring a previous session on app launch
  /// - Checking if a user is already signed in
  /// - Avoiding unnecessary UI prompts
  ///
  /// Returns the signed-in account if successful, or null if:
  /// - No user was previously signed in
  /// - The previous session expired
  /// - User revoked access
  ///
  /// Example:
  /// ```dart
  /// final account = await authService.silentSignIn();
  /// if (account != null) {
  ///   print('Auto-signed in as: ${account.email}');
  /// } else {
  ///   // Show sign-in button
  /// }
  /// ```
  Future<GoogleSignInAccount?> silentSignIn() async {
    await init();

    final result = _googleSignIn.attemptLightweightAuthentication();

    final GoogleSignInAccount? account;
    if (result is Future<GoogleSignInAccount?>) {
      account = await result;
    } else {
      account = result as GoogleSignInAccount?;
    }

    _currentUser = account;
    return account;
  }

  // ========== Token Management ==========

  /// Retrieves authentication tokens for the given account.
  ///
  /// Returns a [GoogleSignInAuthentication] object containing:
  /// - Access token: For API calls
  /// - ID token: For identity verification
  ///
  /// Note: This is a synchronous getter that returns a Future when accessed.
  /// Use it like: `final auth = await account.authentication;`
  GoogleSignInAuthentication getTokens(GoogleSignInAccount account) {
    return account.authentication;
  }

  /// Requests an access token for specific OAuth scopes.
  ///
  /// This method:
  /// 1. Checks if authorization already exists for the requested scopes
  /// 2. If not, prompts the user to authorize the scopes
  /// 3. Returns the access token
  ///
  /// Parameters:
  /// - [scopes]: List of OAuth scopes to request (e.g., ['https://www.googleapis.com/auth/drive'])
  ///
  /// Returns the access token string, or null if authorization fails.
  ///
  /// Example:
  /// ```dart
  /// final token = await authService.getAccessToken([
  ///   'https://www.googleapis.com/auth/drive.readonly',
  /// ]);
  /// ```
  Future<String?> getAccessToken(List<String> scopes) async {
    await init();

    final authClient = _googleSignIn.authorizationClient;

    // Try to get existing authorization
    var auth = await authClient.authorizationForScopes(scopes);

    // If not authorized, request authorization
    auth ??= await authClient.authorizeScopes(scopes);

    return auth.accessToken;
  }

  // ========== Sign Out ==========

  /// Signs out the current user.
  ///
  /// This clears the user's session and removes cached credentials.
  /// After calling this, [currentUser] will be null.
  ///
  /// Example:
  /// ```dart
  /// await authService.signOut();
  /// print('User signed out');
  /// ```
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
        return 'Sign-in was cancelled by the user';
      case 'uiUnavailable':
        return 'Google Sign-In services are currently unavailable';
      case 'clientConfigurationError':
        return 'Application configuration error. Please contact support.';
      case 'networkError':
        return 'Network error. Please check your internet connection.';
      case 'signInRequired':
        return 'Sign-in is required to continue';
      default:
        return 'An unexpected error occurred: ${e.code.name}';
    }
  }
}
