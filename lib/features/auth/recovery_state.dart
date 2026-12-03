import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:clinicmanagementsystem/core/config/supabase_config.dart';

class RecoveryState {
  static final ValueNotifier<bool> pending = ValueNotifier(false);

  /// True when the opened link is a "create your password" link sent to a
  /// brand-new account (not a Forgot Password link).
  static bool isSetupLink = false;

  static String? linkError;
  static String? verifyError; // real reason if the link failed
  static bool _started = false;

  static void start(Uri launchUri) {
    if (_started) return;
    _started = true;

    _inspectLaunchUri(launchUri);

    supabaseClient.auth.onAuthStateChange.listen((data) {
      debugPrint('AUTH EVENT: ${data.event}');
      if (data.event == AuthChangeEvent.passwordRecovery) {
        pending.value = true;
      }
    });
  }

  static void _inspectLaunchUri(Uri uri) {
    final full = uri.toString();
    debugPrint('RECOVERY launch url: $full');

    final hasError = full.contains('error_code=') ||
        full.contains('error=access_denied') ||
        full.contains('otp_expired');
    final isSetup = RegExp(r'[?&#]type=(magiclink|invite|signup|email)(?:&|$)')
        .hasMatch(full);
    final isRecovery = full.contains('type=recovery') ||
        isSetup ||
        full.contains('token_hash=') ||
        RegExp(r'[?&#]code=').hasMatch(full);

    if (hasError) {
      linkError = isSetup
          ? 'This account setup link is invalid or has expired. '
              'Ask the clinic head to send you a new one.'
          : 'This reset link is invalid or has expired. '
              'Please request a new one.';
    } else if (isRecovery) {
      isSetupLink = isSetup;
      pending.value = true;
    }
  }
}
