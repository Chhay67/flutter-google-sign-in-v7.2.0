import 'package:flutter/material.dart';
import 'package:test_google_sign_in_v7/service/google_sign_in_service.dart';

class GoogleSignInPage extends StatefulWidget {
  const GoogleSignInPage({super.key});

  @override
  State<GoogleSignInPage> createState() => _GoogleSignInPageState();
}

class _GoogleSignInPageState extends State<GoogleSignInPage> {


  Future<void> _handleSignIn() async {
    final GoogleAuthService googleAuthService = GoogleAuthService();
    try {

      final account = await googleAuthService.signInWithGoogle();
      final tokens = googleAuthService.getTokens(account);
      final accessToken =await  googleAuthService.getAccessToken(GoogleAuthService.defaultScopes);
      if (!mounted) return;

      debugPrint('Signed in as ${account.email}');
      debugPrint('Access Token: ${tokens.idToken}');
      debugPrint('ID Token: ${tokens.idToken}');
      debugPrint('Access Token : $accessToken');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Signed in as ${account.email}\n'
            'Access Token: ${tokens.idToken}\n'
            'ID Token: ${tokens.idToken}\n'
            'Access Token : $accessToken',
          ),
        ),
      );


    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sign in failed: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Google Sign-In Page')),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsetsGeometry.symmetric(horizontal: 16, vertical: 16),
            sliver: SliverToBoxAdapter(
              child: ElevatedButton(
                onPressed: _handleSignIn,
                child: const Text('Sign in with Google'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
