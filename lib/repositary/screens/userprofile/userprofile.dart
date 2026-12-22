import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../domain/constants/appcolors.dart';
import '../../../domain/services/app_services.dart';
import '../splashpage/siginPage.dart';
import '../widgets/app_page.dart';

class Userprofile extends StatefulWidget {
  const Userprofile({super.key});

  @override
  State<Userprofile> createState() => _UserprofileState();
}

class _UserprofileState extends State<Userprofile> {
  static const _countries = ['Germany', 'India', 'Japan', 'UAE', 'USA'];

  final _user = AppServices.user;
  String? _country;
  bool _signingOut = false;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _loadCountry();
  }

  Future<void> _loadCountry() async {
    if (_user == null) return;
    try {
      final doc = await AppServices.userDoc(_user.uid).get();
      final saved = doc.data()?['country'];
      if (mounted && _country == null && _countries.contains(saved)) {
        setState(() => _country = saved);
      }
    } catch (e) {
      debugPrint('Could not load the country: $e');
    }
  }

  Future<void> _saveCountry(String? country) async {
    if (_user == null || country == null) return;
    final previous = _country;
    setState(() => _country = country);
    try {
      await AppServices.userDoc(_user.uid)
          .set({'country': country}, SetOptions(merge: true));
    } catch (_) {
      if (!mounted) return;
      setState(() => _country = previous);
      showMessage(context, "Couldn't save your country. Try again.");
    }
  }

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    try {
      await GoogleSignIn().signOut();
      await AppServices.auth.signOut();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const Siginpage()),
        (route) => false,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _signingOut = false);
      showMessage(context, "Couldn't sign you out. Try again.");
    }
  }

  Future<void> _deleteAccount() async {
    if (!await _confirmDelete() || !mounted) return;
    setState(() => _deleting = true);
    try {
      final google = GoogleSignIn();
      final account = await google.signIn();
      if (account == null) return; // closed the account picker
      final tokens = await account.authentication;
      await _user!.reauthenticateWithCredential(GoogleAuthProvider.credential(
        accessToken: tokens.accessToken,
        idToken: tokens.idToken,
      ));
      await AppServices.deleteAccount();
      try {
        await google.disconnect();
      } catch (e) {
        debugPrint('Could not disconnect from Google: $e');
      }
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const Siginpage()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        showMessage(
            context,
            e.code == 'user-mismatch'
                ? 'Choose the Google account you play with'
                : "Couldn't delete your account. Try again.");
      }
    } catch (e) {
      debugPrint('Could not delete the account: $e');
      if (mounted) {
        showMessage(context, "Couldn't delete your account. Try again.");
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Future<bool> _confirmDelete() async {
    final delete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.paper,
        title: const Text('Delete your account?'),
        content: const Text(
            'This deletes your profile and removes you from every room. '
            'It cannot be undone. Google asks you to sign in once more first.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep account')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Delete account')),
        ],
      ),
    );
    return delete ?? false;
  }

  void _copyId() {
    Clipboard.setData(ClipboardData(text: _user!.uid));
    showMessage(context, 'Player ID copied');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = _user?.displayName ?? 'Guest';

    return AppPage(
      title: 'Your profile',
      footer: PrimaryButton(
          label: 'Sign out',
          busy: _signingOut,
          onPressed: _deleting ? null : _signOut),
      children: [
        const SizedBox(height: 8),
        PaperPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  PlayerAvatar(
                      name: name, photoUrl: _user?.photoURL, radius: 36),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: text.headlineSmall),
                        if (_user?.email != null)
                          Text(_user!.email!,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodyMedium!
                                  .copyWith(color: AppColors.inkSoft)),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 40, color: AppColors.rule),
              Text('Country', style: text.titleMedium),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                key: ValueKey(_country),
                initialValue: _country,
                isExpanded: true,
                style: text.bodyLarge,
                hint: const Text('Choose country'),
                items: [
                  for (final country in _countries)
                    DropdownMenuItem(value: country, child: Text(country)),
                ],
                onChanged: _saveCountry,
              ),
              if (_user != null) ...[
                const SizedBox(height: 20),
                Text('Player ID', style: text.titleMedium),
                Row(
                  children: [
                    Expanded(
                      child: Text(_user.uid,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium),
                    ),
                    IconButton(
                      tooltip: 'Copy player ID',
                      onPressed: _copyId,
                      icon: const Icon(Icons.copy_rounded, size: 20),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (_user != null) ...[
          const SizedBox(height: 12),
          TextButton(
            onPressed: _deleting || _signingOut ? null : _deleteAccount,
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(_deleting ? 'Deleting account' : 'Delete account'),
          ),
        ],
      ],
    );
  }
}
