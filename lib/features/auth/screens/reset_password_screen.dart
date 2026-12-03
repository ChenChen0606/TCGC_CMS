import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:clinicmanagementsystem/features/auth/recovery_state.dart';
import 'package:clinicmanagementsystem/core/config/supabase_config.dart';
import 'package:clinicmanagementsystem/core/theme/app_colors.dart';
import 'package:clinicmanagementsystem/features/auth/screens/login_screen.dart';
import 'package:clinicmanagementsystem/core/platform/browser_tabs.dart';
import 'package:clinicmanagementsystem/core/services/app_warmup.dart';
import 'package:clinicmanagementsystem/features/account/services/account_service.dart';
import 'package:clinicmanagementsystem/features/auth/screens/splash_screen.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final p = _pass.text;
    final strong = p.length >= 10 &&
        RegExp(r'[A-Z]').hasMatch(p) &&
        RegExp(r'[a-z]').hasMatch(p) &&
        RegExp(r'\d').hasMatch(p);
    if (!strong) {
      setState(() => _error =
          'Password must be at least 10 characters with an uppercase letter, '
              'a lowercase letter, and a number.');
      return;
    }
    if (p != _confirm.text) {
      setState(() => _error = 'The two passwords do not match.');
      return;
    }
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    // Capture these BEFORE navigating away.
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);

    try {
      final res =
          await supabaseClient.auth.updateUser(UserAttributes(password: p));
      final changedEmail = res.user?.email ?? 'unknown';
      debugPrint('RESET: password updated for $changedEmail (${res.user?.id})');

      final uid = supabaseClient.auth.currentUser?.id;
      if (uid != null) {
        try {
          await supabaseClient
              .from('useraccount')
              .update({'must_change_password': false}).eq('user_id', uid);
        } catch (e) {
          debugPrint('RESET: useraccount update failed: $e');
        }
      }

      await supabaseClient.auth.signOut();
      RecoveryState.pending.value = false;

      nav.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
      messenger.showSnackBar(SnackBar(
        duration: const Duration(seconds: 8),
        content: Text('Password changed for $changedEmail. '
            'Please sign in with your new password.'),
      ));
      return;
    } on AuthException catch (e) {
      debugPrint('RESET ERROR: ${e.statusCode} ${e.message}');
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (e) {
      debugPrint('RESET ERROR: $e');
      if (!mounted) return;
      setState(() => _error = 'Could not change the password: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _cancel() async {
    await supabaseClient.auth.signOut();
    RecoveryState.pending.value = false;
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  InputDecoration _deco(String hint) => InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.lock_outline_rounded,
            color: AppColors.primary, size: 20),
        filled: true,
        fillColor: AppColors.fieldFill,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.primary, width: 2)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgAlt,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                      color: AppColors.shadowStrong,
                      blurRadius: 40,
                      offset: Offset(0, 16)),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Set a new password',
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textDark)),
                  const SizedBox(height: 6),
                  const Text('Create a password you have not used before.',
                      style:
                          TextStyle(color: AppColors.textSub, fontSize: 13.5)),
                  const SizedBox(height: 22),
                  TextField(
                    controller: _pass,
                    obscureText: _obscure,
                    decoration: _deco('New password').copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(_obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _confirm,
                    obscureText: _obscure,
                    onSubmitted: (_) => _save(),
                    decoration: _deco('Confirm new password'),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!,
                        style: const TextStyle(
                            color: AppColors.danger, fontSize: 13)),
                  ],
                  const SizedBox(height: 22),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: _saving ? null : _save,
                      style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14))),
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('Save password',
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  TextButton(
                    onPressed: _saving ? null : _cancel,
                    child: const Text('Back to sign in'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// NEW ACCOUNT SETUP (not Forgot Password)
// ===========================================================================

/// True when the person who just opened an email link is a brand-new account
/// that has never chosen its own password. Those people get the welcome /
/// setup screen. Everyone else (Forgot Password) gets the reset screen.
Future<bool> shouldShowSetupScreen() async {
  if (RecoveryState.isSetupLink) return true;
  try {
    final user = supabaseClient.auth.currentUser;
    if (user == null) return false;
    final s = await AccountService.openSession(user);
    return s?.mustChangePassword ?? false;
  } catch (_) {
    return false;
  }
}

/// Shown to a new account (created by the clinic head) when they open the
/// "create your password" email. This is NOT the Forgot Password screen.
class SetupPasswordScreen extends StatefulWidget {
  const SetupPasswordScreen({super.key});

  @override
  State<SetupPasswordScreen> createState() => _SetupPasswordScreenState();
}

class _SetupPasswordScreenState extends State<SetupPasswordScreen> {
  final _pass = TextEditingController();
  final _confirm = TextEditingController();

  bool _obscure = true;
  bool _saving = false;
  String? _error;

  String _name = '';
  String _username = '';
  String _role = '';

  // True only once we have confirmed the signed-in person is a NEW account
  // (never chose their own password). Anyone else is sent away untouched.
  bool _verified = false;

  @override
  void initState() {
    super.initState();
    // After the first frame: ScaffoldMessenger can't be looked up in initState.
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadWho());
  }

  Future<void> _loadWho() async {
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final user = supabaseClient.auth.currentUser;
      // Ask the server first: a leftover login for an account that no longer
      // exists must never be treated as the new user.
      final valid = user != null && await RecoveryState.sessionIsValid();
      final s = valid ? await AccountService.openSession(user) : null;
      if (!mounted) return;

      if (s == null) {
        // No valid session (link failed or expired).
        RecoveryState.pending.value = false;
        RecoveryState.isSetupLink = false;
        RecoveryState.linkError =
            'This setup link could not be verified. Ask the clinic head to '
            'send you a new one.';
        nav.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
        return;
      }

      if (!s.mustChangePassword) {
        // Not a new account (for example the head's own session). Do not
        // touch this password; just go to that person's dashboard.
        RecoveryState.pending.value = false;
        RecoveryState.isSetupLink = false;
        nav.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => homeScreenFor(s)),
          (_) => false,
        );
        messenger.showSnackBar(const SnackBar(
            content: Text('That link is only for new accounts.')));
        return;
      }

      setState(() {
        _name = s.name;
        _username = s.username;
        _role = s.role;
        _verified = true;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  // ---- rules -------------------------------------------------------------
  bool get _lenOk => _pass.text.length >= 10;
  bool get _upperOk => RegExp(r'[A-Z]').hasMatch(_pass.text);
  bool get _lowerOk => RegExp(r'[a-z]').hasMatch(_pass.text);
  bool get _digitOk => RegExp(r'\d').hasMatch(_pass.text);
  bool get _strong => _lenOk && _upperOk && _lowerOk && _digitOk;
  bool get _matches => _confirm.text.isNotEmpty && _confirm.text == _pass.text;

  int get _score =>
      [_lenOk, _upperOk, _lowerOk, _digitOk].where((e) => e).length;

  Color get _scoreColor => switch (_score) {
        0 || 1 => AppColors.danger,
        2 => AppColors.warning,
        3 => AppColors.info,
        _ => AppColors.success,
      };

  String get _scoreLabel => _pass.text.isEmpty
      ? ''
      : switch (_score) {
          0 || 1 => 'Too weak',
          2 => 'Getting there',
          3 => 'Almost there',
          _ => 'Strong password',
        };

  // ---- actions -----------------------------------------------------------
  Future<void> _save() async {
    if (!_verified) return;
    if (!_strong) {
      setState(() => _error = 'Please meet all the password rules below.');
      return;
    }
    if (_pass.text != _confirm.text) {
      setState(() => _error = 'The two passwords do not match.');
      return;
    }
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final nav = Navigator.of(context);

    try {
      await AccountService.changePassword(_pass.text);

      RecoveryState.pending.value = false;
      RecoveryState.isSetupLink = false;

      final user = supabaseClient.auth.currentUser;
      final session =
          user == null ? null : await AccountService.openSession(user);

      if (session == null) {
        nav.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
        return;
      }

      AppWarmup.start();
      resetTabHistory();
      nav.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => homeScreenFor(session)),
        (_) => false,
      );
    } catch (e) {
      debugPrint('SETUP: save failed: $e');
      if (!mounted) return;

      if (AccountService.isStaleLoginError(e)) {
        // This browser's login points at an account id that no longer exists
        // (for example the account was deleted and registered again). The
        // person's real account is fine, so instead of a dead end: drop the
        // stale login and email them a brand-new setup link right now.
        try {
          await supabaseClient.auth.signOut(scope: SignOutScope.local);
        } catch (_) {}
        final sentTo =
            await AccountService.sendFreshSetupLinkForUsername(_username);
        RecoveryState.pending.value = false;
        RecoveryState.isSetupLink = false;
        RecoveryState.linkError = sentTo != null
            ? 'That link was tied to an old sign-in in this browser. We sent '
                'a NEW link to $sentTo. Open the newest email to create your '
                'password.'
            : 'That link is no longer valid. Ask the clinic head to send you '
                'a new one.';
        if (!mounted) return;
        nav.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
        return;
      }

      setState(() {
        _saving = false;
        _error = AccountService.friendlyPasswordError(e);
      });
    }
  }

  Future<void> _cancel() async {
    await supabaseClient.auth.signOut();
    RecoveryState.pending.value = false;
    RecoveryState.isSetupLink = false;
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_verified) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primary,
              AppColors.primaryDark,
              AppColors.primaryDeep
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(builder: (context, c) {
            final wide = c.maxWidth >= 860;
            final card = _formCard(showHeader: !wide);
            if (!wide) {
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(18),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: card,
                  ),
                ),
              );
            }
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 980),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(flex: 5, child: _welcomePanel()),
                      const SizedBox(width: 40),
                      Expanded(flex: 5, child: card),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _welcomePanel() {
    Widget step(IconData icon, String title, String sub, {bool done = false}) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: done ? Colors.white : Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(done ? Icons.check_rounded : icon,
                color: done ? AppColors.primaryDark : Colors.white, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15)),
              const SizedBox(height: 2),
              Text(sub,
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.78),
                      fontSize: 13,
                      height: 1.4)),
            ]),
          ),
        ]),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.16),
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Text('TCGC CLINIC MANAGEMENT SYSTEM',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8)),
        ),
        const SizedBox(height: 22),
        Text(
          _name.isEmpty ? 'Welcome aboard!' : 'Welcome, $_name!',
          style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.w900,
              height: 1.1,
              letterSpacing: -1),
        ),
        const SizedBox(height: 12),
        Text(
          'The clinic head created your account. Create your own private '
          'password to activate it.',
          style: TextStyle(
              color: Colors.white.withOpacity(0.85), fontSize: 15, height: 1.5),
        ),
        const SizedBox(height: 32),
        step(Icons.person_add_alt_1_rounded, 'Account created',
            'Your clinic head registered you.',
            done: true),
        step(Icons.lock_outline_rounded, 'Create your password',
            'Only you will know it. Nobody else is ever given a copy.'),
        step(Icons.dashboard_outlined, 'Start using the clinic system',
            'You will go straight to your dashboard.'),
      ],
    );
  }

  Widget _formCard({required bool showHeader}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 30, 28, 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadowStrong,
              blurRadius: 48,
              offset: Offset(0, 24)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.waving_hand_rounded,
                  color: AppColors.primaryDark, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _name.isEmpty
                      ? 'Welcome to TCGC Clinic! To sign in to your new '
                          'account, please create your own password below.'
                      : 'Welcome to TCGC Clinic, $_name! To sign in to your '
                          'new account, please create your own password '
                          'below.',
                  style: const TextStyle(
                      color: AppColors.primaryDeep,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      height: 1.45),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          const Text('Create your password',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textDark,
                  letterSpacing: -0.5)),
          const SizedBox(height: 6),
          const Text(
              'This will be the password you use every time you sign in.',
              style: TextStyle(
                  color: AppColors.textSub, fontSize: 13.5, height: 1.45)),
          if (_username.isNotEmpty || _role.isNotEmpty) ...[
            const SizedBox(height: 16),
            _accountChip(),
          ],
          const SizedBox(height: 20),
          _label('Password'),
          TextField(
            controller: _pass,
            obscureText: _obscure,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
            decoration: _deco('At least 10 characters').copyWith(
              suffixIcon: IconButton(
                icon: Icon(_obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _meter(),
          const SizedBox(height: 14),
          _label('Confirm password'),
          TextField(
            controller: _confirm,
            obscureText: _obscure,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _save(),
            decoration: _deco('Type it again').copyWith(
              suffixIcon: _confirm.text.isEmpty
                  ? null
                  : Icon(
                      _matches
                          ? Icons.check_circle_rounded
                          : Icons.cancel_rounded,
                      color: _matches ? AppColors.success : AppColors.danger,
                      size: 20),
            ),
          ),
          const SizedBox(height: 14),
          _rules(),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.dangerContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(children: [
                const Icon(Icons.error_outline,
                    color: AppColors.danger, size: 16),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(_error!,
                        style: const TextStyle(
                            color: AppColors.danger, fontSize: 13))),
              ]),
            ),
          ],
          const SizedBox(height: 22),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: (_saving || !_strong || !_matches) ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Activate my account',
                            style: TextStyle(
                                fontSize: 15.5, fontWeight: FontWeight.bold)),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: _saving ? null : _cancel,
            child: const Text('Back to sign in'),
          ),
          const Center(
            child: Text('setup build 2026-12-03b',
                style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
          ),
        ],
      ),
    );
  }

  Widget _accountChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(children: [
        const Icon(Icons.account_circle_outlined,
            color: AppColors.primary, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (_username.isNotEmpty)
              Text(_username,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppColors.textDark)),
            if (_role.isNotEmpty)
              Text(_role,
                  style: const TextStyle(
                      fontSize: 12.5, color: AppColors.textSub)),
          ]),
        ),
        const Text('Your username',
            style: TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
      ]),
    );
  }

  Widget _meter() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(
        children: List.generate(4, (i) {
          final on = i < _score && _pass.text.isNotEmpty;
          return Expanded(
            child: Container(
              height: 5,
              margin: EdgeInsets.only(right: i == 3 ? 0 : 6),
              decoration: BoxDecoration(
                color: on ? _scoreColor : AppColors.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          );
        }),
      ),
      if (_scoreLabel.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text(_scoreLabel,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: _scoreColor)),
      ],
    ]);
  }

  Widget _rules() {
    Widget rule(bool ok, String text) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ok ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 15,
                color: ok ? AppColors.success : AppColors.borderStrong),
            const SizedBox(width: 6),
            Text(text,
                style: TextStyle(
                    fontSize: 12.5,
                    color: ok ? AppColors.textDark : AppColors.textSub)),
          ],
        );
    return Wrap(spacing: 16, runSpacing: 8, children: [
      rule(_lenOk, '10+ characters'),
      rule(_upperOk, 'Uppercase (A–Z)'),
      rule(_lowerOk, 'Lowercase (a–z)'),
      rule(_digitOk, 'A number (0–9)'),
    ]);
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 2),
        child: Text(t,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textMain)),
      );

  InputDecoration _deco(String hint) => InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.lock_outline_rounded,
            color: AppColors.primary, size: 20),
        filled: true,
        fillColor: AppColors.fieldFill,
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.primary, width: 2)),
      );
}
