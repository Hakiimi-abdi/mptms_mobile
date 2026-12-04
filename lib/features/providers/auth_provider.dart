import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mptms_mobile/features/services/auth_service.dart';

final authServiceProvider = Provider<AuthService>((Ref ref) {
  return AuthService();
});

final authStateProvider = StreamProvider<User?>((Ref ref) {
  final authService = ref.watch(authServiceProvider);
  return authService.authStateChanges;
});

final userProfileProvider =
    StreamProvider.autoDispose<DocumentSnapshot<Map<String, dynamic>>?>((
      Ref ref,
    ) {
      final user = ref.watch(authStateProvider).value;
      if (user == null) return Stream.value(null);
      return ref.watch(authServiceProvider).profileSnapshots(user.uid);
    });
