import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../state/providers.dart';
import '../../widgets/google_auth_button.dart';
import 'register_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _isGoogleLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await ref.read(authNotifierProvider.notifier).signIn(
            _emailController.text.trim(),
            _passwordController.text,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('auth.login.success')),
            backgroundColor: const Color(0xFF06D6A0),
          ),
        );
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) _handleFirebaseAuthError(e);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.tr('auth.login.failed', {
                'error': e.toString().replaceAll('Exception:', '').trim(),
              }),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isGoogleLoading = true);

    try {
      final signedIn =
          await ref.read(authNotifierProvider.notifier).signInWithGoogle();

      if (mounted && signedIn) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('auth.login.google_success')),
            backgroundColor: const Color(0xFF06D6A0),
          ),
        );
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) _handleFirebaseAuthError(e);
    } catch (e) {
      if (mounted) {
        _showAuthErrorDialog(
          title: context.tr('auth.login.google_error_title'),
          message: e.toString().replaceAll('Exception:', '').trim(),
        );
      }
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  Future<void> _handleForgotPassword() async {
    final emailCtrl = TextEditingController(text: _emailController.text.trim());
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('auth.login.reset_title')),
        content: TextField(
          controller: emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: ctx.tr('auth.login.reset_email'),
            prefixIcon: const Icon(Icons.email_outlined),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('common.cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('auth.login.reset_send')),
          ),
        ],
      ),
    );

    final email = emailCtrl.text.trim();
    emailCtrl.dispose();
    if (confirmed != true || email.isEmpty || !email.contains('@')) return;

    try {
      await ref.read(authNotifierProvider.notifier).sendPasswordResetEmail(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('auth.login.reset_sent', {'email': email})),
            backgroundColor: const Color(0xFF06D6A0),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) _handleFirebaseAuthError(e);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('auth.login.reset_failed', {'error': '$e'})),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _handleFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'user-not-found':
      case 'wrong-password':
        _showAuthErrorDialog(
          title: context.tr('auth.login.err_credentials_title'),
          message: context.tr('auth.login.err_credentials'),
        );
        break;
      case 'invalid-email':
        _showAuthErrorDialog(
          title: context.tr('auth.login.err_email_title'),
          message: context.tr('auth.login.err_email'),
        );
        break;
      case 'user-disabled':
        _showAuthErrorDialog(
          title: context.tr('auth.login.err_disabled_title'),
          message: context.tr('auth.login.err_disabled'),
        );
        break;
      case 'too-many-requests':
        _showAuthErrorDialog(
          title: context.tr('auth.login.err_too_many_title'),
          message: context.tr('auth.login.err_too_many'),
        );
        break;
      case 'operation-not-allowed':
        _showAuthErrorDialog(
          title: context.tr('auth.login.err_not_enabled_title'),
          message: context.tr('auth.login.err_not_enabled'),
        );
        break;
      case 'network-request-failed':
        _showAuthErrorDialog(
          title: context.tr('auth.login.err_network_title'),
          message: context.tr('auth.login.err_network'),
        );
        break;
      default:
        _showAuthErrorDialog(
          title: context.tr('auth.login.err_default_title'),
          message: e.message ?? e.code,
        );
    }
  }

  void _showAuthErrorDialog({
    required String title,
    required String message,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.orange),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: const TextStyle(fontSize: 18))),
          ],
        ),
        content: Text(message, style: const TextStyle(fontSize: 13, height: 1.4)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('common.ok')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = _isLoading || _isGoogleLoading;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('auth.login.title')),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // App Logo Icon
                  Center(
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.primary, AppTheme.primaryLight],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primary.withAlpha(80),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.travel_explore,
                        size: 42,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Welcome Heading
                  Text(
                    context.tr('auth.login.welcome'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr('auth.login.subtitle'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.textMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 28),

                  // Email Input
                  TextFormField(
                    controller: _emailController,
                    enabled: !busy,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: context.tr('auth.login.email'),
                      prefixIcon: const Icon(Icons.email_outlined),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return context.tr('auth.login.email_required');
                      }
                      if (!val.contains('@')) {
                        return context.tr('auth.login.email_invalid');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Password Input with toggle
                  TextFormField(
                    controller: _passwordController,
                    enabled: !busy,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: context.tr('auth.login.password'),
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: context.textFaint,
                        ),
                        onPressed: () {
                          setState(() => _obscurePassword = !_obscurePassword);
                        },
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.isEmpty) {
                        return context.tr('auth.login.password_required');
                      }
                      return null;
                    },
                    onFieldSubmitted: (_) => _handleLogin(),
                  ),

                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: busy ? null : _handleForgotPassword,
                      child: Text(
                        context.tr('auth.login.forgot'),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Email Login Button
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: busy ? null : _handleLogin,
                      child: _isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                          : Text(
                              context.tr('auth.login.sign_in_email'),
                              style: const TextStyle(fontSize: 16),
                            ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  const AuthMethodDivider(),
                  const SizedBox(height: 18),

                  // Google Sign-In Button
                  GoogleAuthButton(
                    label: context.tr('auth.login.google'),
                    isLoading: _isGoogleLoading,
                    onPressed: busy ? null : _handleGoogleSignIn,
                  ),
                  const SizedBox(height: 20),

                  // Register Link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        context.tr('auth.login.no_account'),
                        style: TextStyle(color: context.textMuted),
                      ),
                      TextButton(
                        onPressed: busy
                            ? null
                            : () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const RegisterScreen(),
                                  ),
                                );
                              },
                        child: Text(
                          context.tr('auth.login.sign_up'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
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
