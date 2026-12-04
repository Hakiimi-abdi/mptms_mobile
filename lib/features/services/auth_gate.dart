import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mptms_mobile/core/theme/app_theme.dart';
import 'package:mptms_mobile/features/providers/auth_provider.dart';
import 'package:mptms_mobile/features/screens/dashboard_screen.dart';
import 'package:mptms_mobile/features/screens/login_screen.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signOut = ref.read(authServiceProvider).signOut;
    return ref
        .watch(authStateProvider)
        .when(
          loading: () => const _Loading(),
          error: (_, _) => _Blocked(
            'Could not check your sign-in. Please try again.',
            onSignOut: signOut,
          ),
          data: (user) {
            if (user == null) return const LoginScreen();
            return ref
                .watch(userProfileProvider)
                .when(
                  loading: () => const _Loading(),
                  error: (_, _) => _Blocked(
                    'Could not load your account. Check your connection.',
                    onSignOut: signOut,
                  ),
                  data: (snap) {
                    if (snap == null) return const _Loading();
                    if (!snap.exists) {
                      if (snap.metadata.isFromCache) {
                        return _Blocked(
                          'Connect to the internet to continue.',
                          onSignOut: signOut,
                        );
                      }
                      return _Blocked(
                        'Your account is not set up yet. '
                        'Contact the municipal office.',
                        onSignOut: signOut,
                      );
                    }
                    final p = snap.data()!;
                    if (p['active'] != true) {
                      return _Blocked(
                        'This account has been deactivated. '
                        'Contact the municipal office.',
                        onSignOut: signOut,
                      );
                    }
                    if (p['role'] != 'agent') {
                      return _Blocked(
                        'This app is for field agents. '
                        'Use the staff website instead.',
                        onSignOut: signOut,
                      );
                    }
                    return const DashboardScreen();
                  },
                );
          },
        );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _Blocked extends StatelessWidget {
  const _Blocked(this.message, {required this.onSignOut});
  final String message;
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 48,
                  color: AppColors.textMuted,
                ),
                const SizedBox(height: 16),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.4,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: onSignOut,
                  child: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
