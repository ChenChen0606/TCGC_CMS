import 'dart:async';

import 'package:clinicmanagementsystem/features/auth/recovery_state.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:clinicmanagementsystem/app/app.dart';
import 'package:flutter/services.dart';
import 'package:clinicmanagementsystem/core/theme/app_colors.dart';
import 'package:clinicmanagementsystem/core/config/supabase_config.dart';
import 'package:clinicmanagementsystem/core/services/reference_data_service.dart';
import 'package:clinicmanagementsystem/core/services/data_tracker.dart';
import 'package:clinicmanagementsystem/core/services/profile_state.dart';
import 'package:clinicmanagementsystem/core/platform/browser_tabs.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureUrlStrategy(); // /reports instead of /#reports
  // Capture the URL before anything can rewrite it.
  final launchUri = Uri.base;
  debugPrint('MAIN launch uri: $launchUri');

  await initSupabase();

  // Verify the token_hash link (works in any browser, no PKCE needed).
  // "recovery" = Forgot Password. The others are the one-time link a new
  // account gets so they can create their own password.
  final tokenHash = launchUri.queryParameters['token_hash'];
  final linkType = launchUri.queryParameters['type'];
  final otpType = switch (linkType) {
    'recovery' => OtpType.recovery,
    'magiclink' => OtpType.magiclink,
    'invite' => OtpType.invite,
    'signup' => OtpType.signup,
    'email' => OtpType.email,
    _ => null,
  };
  if (tokenHash != null && otpType != null) {
    // Whoever is signed in in this browser (for example the clinic head who
    // just created the account) must NOT be reused. If the link then fails,
    // nobody is signed in, instead of the wrong person's password being
    // changed.
    try {
      await supabaseClient.auth.signOut(scope: SignOutScope.local);
    } catch (_) {}
    try {
      await supabaseClient.auth.verifyOTP(
        tokenHash: tokenHash,
        type: otpType,
      );
      debugPrint('LINK: token_hash verified OK ($linkType)');
    } on AuthException catch (e) {
      debugPrint('LINK: verifyOTP failed: ${e.message}');
      RecoveryState.verifyError = e.message;
    } catch (e) {
      debugPrint('LINK: verifyOTP failed: $e');
      RecoveryState.verifyError = '$e';
    }
  }

  // Old ?code= links (fallback)
  final code = launchUri.queryParameters['code'];
  if (code != null) {
    // A login left over from an old (for example deleted) account must not
    // stand in for the person this link was made for. Give Supabase a moment
    // to finish its own sign-in from the link, then drop the leftover login
    // if the server says it is no longer valid.
    if (supabaseClient.auth.currentSession != null) {
      await Future.delayed(const Duration(milliseconds: 600));
      await RecoveryState.sessionIsValid(); // clears it when it is stale
    }
    for (var i = 0; i < 8 && supabaseClient.auth.currentSession == null; i++) {
      await Future.delayed(const Duration(milliseconds: 250));
    }
    if (supabaseClient.auth.currentSession == null) {
      try {
        await supabaseClient.auth.exchangeCodeForSession(code);
      } catch (e) {
        debugPrint('RECOVERY: manual code exchange failed: $e');
        RecoveryState.verifyError = '$e';
      }
    }
  }

  // Old-style links carry the tokens in the #fragment. Supabase signs the
  // person in from them on its own; if the browser held a login for an
  // account that no longer exists, make sure it cannot be the one in use.
  if (launchUri.toString().contains('access_token=') &&
      supabaseClient.auth.currentSession != null) {
    await Future.delayed(const Duration(milliseconds: 600));
    await RecoveryState.sessionIsValid(); // clears it when it is stale
  }

  installHistoryRouteGuard(); // AFTER Supabase has consumed the URL

  RecoveryState.start(launchUri);

  ErrorWidget.builder = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    return Material(
      color: AppColors.dangerContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('This screen failed to load.',
                  style: TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.bold,
                      fontSize: 15)),
              const SizedBox(height: 8),
              Text(
                details.exceptionAsString(),
                style: const TextStyle(color: AppColors.danger, fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
  };

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  supabaseClient.auth.onAuthStateChange.listen((event) {
    if (event.session == null) {
      // Signed out: forget every cached list and the shared name so the
      // next user never sees the previous user's data.
      DataTracker.invalidateAll();
      ProfileState.clear();
      return;
    }
    ReferenceCatalog.loadAfterSignIn();
  });

  // Started before the first frame but NOT awaited: the app window opens
  // right away instead of staying blank until these tables are downloaded.
  // Screens wait for it themselves where they need it.
  unawaited(ReferenceCatalog.loadQuietly());

  runApp(const TCGCClinicApp());

  if (browserHistoryEnabled) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      SystemNavigator.selectMultiEntryHistory();
    });
  }
}
