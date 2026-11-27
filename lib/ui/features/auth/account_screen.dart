import 'package:flutter/material.dart';

import '../../../data/services/firebase_service.dart';
import '../../core/pixel_widgets.dart';
import '../../core/theme.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _googleSignIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await FirebaseService.instance.signInWithGoogle();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fb = FirebaseService.instance;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ACCOUNT & CLOUD',
          style: TextStyle(
            fontFamily: MementoTheme.monoFont,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: fb,
        builder: (context, _) {
          final signedIn = fb.isSignedInWithAccount;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              PixelPanel(
                headerTitle: signedIn
                    ? 'SIGNED IN // CLOUD ENABLED'
                    : 'GOOGLE ACCOUNT // CLOUD SYNC',
                backgroundColor:
                    signedIn ? MementoTheme.sage : MementoTheme.surface,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      signedIn
                          ? fb.userDisplayLabel
                          : 'Sign in with your Google Account to back up selected Case Folders to your personal Firebase Cloud.',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: MementoTheme.ink,
                        height: 1.45,
                      ),
                    ),
                    if (signedIn && fb.currentUser?.email != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        fb.currentUser!.email!,
                        style: const TextStyle(
                          fontSize: 11,
                          color: MementoTheme.greyDark,
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: 11,
                          color: MementoTheme.rose,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    if (signedIn)
                      OutlinedButton.icon(
                        onPressed: _busy ? null : fb.signOut,
                        icon: const Icon(Icons.logout, size: 16),
                        label: const Text('SIGN OUT'),
                      )
                    else
                      FilledButton.icon(
                        onPressed: _busy ? null : _googleSignIn,
                        icon: const Icon(
                          Icons.account_circle_outlined,
                          size: 18,
                        ),
                        label: Text(
                          _busy ? 'CONNECTING...' : 'CONTINUE WITH GOOGLE',
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
