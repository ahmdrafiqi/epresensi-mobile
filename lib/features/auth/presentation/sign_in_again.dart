import 'package:e_presensimobile/app/router/app_router.dart';
import 'package:e_presensimobile/features/auth/data/session_store.dart';
import 'package:flutter/material.dart';

/// Drops the expired session and opens Login.
Future<void> signInAgain(BuildContext context) async {
  try {
    await SecureSessionStore().clearSession();
  } on Exception {
    // Login replaces the stored session anyway.
  }
  if (!context.mounted) return;
  Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false);
}
