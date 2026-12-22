import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../domain/constants/appcolors.dart';
import '../../../domain/services/app_services.dart';
import '../selectmode/selectmode.dart';
import '../widgets/app_page.dart';
import '../widgets/bingo_ball.dart';
import '../widgets/bingo_card.dart';

class Siginpage extends StatefulWidget {
  const Siginpage({super.key});

  @override
  State<Siginpage> createState() => _SiginpageState();
}

class _SiginpageState extends State<Siginpage> {
  bool _busy = false;

  Future<void> _signInWithGoogle() async {
    setState(() => _busy = true);
    try {
      final googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) return; // the player closed the account picker

      final googleAuth = await googleUser.authentication;
      final result = await AppServices.auth.signInWithCredential(
        GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        ),
      );

      final user = result.user;
      if (user == null) return;
      await _createProfileIfNew(user);

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const Selectmode()),
      );
    } catch (e) {
      debugPrint('Sign-in failed: $e');
      if (mounted) {
        showMessage(context,
            "Couldn't sign you in. Check your connection and try again.");
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createProfileIfNew(User user) async {
    final doc = AppServices.userDoc(user.uid);
    if ((await doc.get()).exists) return;
    await doc.set({
      'uid': user.uid,
      'name': user.displayName ?? '',
      'email': user.email ?? '',
      'photo': user.photoURL ?? '',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppPage(
      footer: FilledButton(
        onPressed: _busy ? null : _signInWithGoogle,
        style: FilledButton.styleFrom(
          disabledBackgroundColor: AppColors.ink.withValues(alpha: 0.55),
          disabledForegroundColor: AppColors.paper,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 28,
              height: 28,
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                  color: AppColors.paper, shape: BoxShape.circle),
              child: _busy
                  ? const CircularProgressIndicator(strokeWidth: 2)
                  : Image.asset('assets/images/google.webp'),
            ),
            const SizedBox(width: 12),
            Flexible(
                child: Text(_busy ? 'Signing in' : 'Continue with Google')),
          ],
        ),
      ),
      children: [
        const Center(child: BingoWordmark()),
        const SizedBox(height: 28),
        // A finished sheet: the middle row and one diagonal are complete.
        const ExcludeSemantics(
          child: IgnorePointer(
            child: BingoCard(
              color: Color(0xFF6D1FF0),
              numbers: [
                7, 19, 3, 22, 14, //
                25, 11, 8, 1, 17,
                4, 16, 12, 23, 9,
                20, 2, 18, 5, 13,
                10, 24, 6, 15, 21,
              ],
              called: {4, 16, 12, 23, 9, 7, 11, 5, 21, 22, 24, 17},
            ),
          ),
        ),
        const SizedBox(height: 28),
        Text('Five lines wins', style: text.displaySmall),
        const SizedBox(height: 8),
        Text(
          'Take turns calling numbers. Every line you finish earns a letter, '
          'and the first to spell BINGO wins.',
          style: text.bodyLarge,
        ),
      ],
    );
  }
}
