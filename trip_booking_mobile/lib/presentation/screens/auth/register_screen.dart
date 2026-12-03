import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../state/providers.dart';
import '../../widgets/google_auth_button.dart';
import 'login_screen.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _agreeToTerms = true;
  bool _isLoading = false;
  bool _isGoogleLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreeToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('auth.register.terms_required')),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await ref.read(authNotifierProvider.notifier).signUp(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            name: _nameController.text.trim(),
            phone: _phoneController.text.trim(),
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('auth.register.success')),
            backgroundColor: const Color(0xFF06D6A0),
          ),
        );
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) _showFirebaseErrorDialog(e);
    } catch (e) {
      if (mounted) {
        _showErrorDialog(
          title: context.tr('auth.register.error_title'),
          message: context.tr('auth.register.failed', {
            'error': e.toString().replaceAll('Exception:', '').trim(),
          }),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogleSignUp() async {
    setState(() => _isGoogleLoading = true);

    try {
      final signedIn =
          await ref.read(authNotifierProvider.notifier).signInWithGoogle();

      if (mounted && signedIn) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('auth.register.google_success')),
            backgroundColor: const Color(0xFF06D6A0),
          ),
        );
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) _showFirebaseErrorDialog(e);
    } catch (e) {
      if (mounted) {
        _showErrorDialog(
          title: context.tr('auth.register.google_error_title'),
          message: e.toString().replaceAll('Exception:', '').trim(),
        );
      }
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  void _showFirebaseErrorDialog(FirebaseAuthException e) {
    IconData icon = Icons.error_outline;
    String message;

    switch (e.code) {
      case 'email-already-in-use':
        icon = Icons.account_circle_outlined;
        message = context.tr('auth.register.err_email_in_use');
        break;
      case 'weak-password':
        message = context.tr('auth.register.err_weak_password');
        break;
      case 'invalid-email':
        message = context.tr('auth.register.err_email');
        break;
      case 'operation-not-allowed':
        message = context.tr('auth.register.err_not_enabled');
        break;
      case 'network-request-failed':
        icon = Icons.wifi_off;
        message = context.tr('auth.register.err_network');
        break;
      default:
        message = e.message ?? e.code;
    }

    _showErrorDialog(
      title: context.tr('auth.register.error_title'),
      message: message,
      icon: icon,
    );
  }

  void _showErrorDialog({
    required String title,
    required String message,
    IconData icon = Icons.error_outline,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(icon, color: Colors.red),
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
        title: Text(context.tr('auth.register.title')),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.tr('auth.register.heading'),
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr('auth.register.subtitle'),
                    style: TextStyle(color: context.textMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 22),

                  // Quick Google Sign-Up Button
                  GoogleAuthButton(
                    label: context.tr('auth.register.google'),
                    isLoading: _isGoogleLoading,
                    onPressed: busy ? null : _handleGoogleSignUp,
                  ),
                  const SizedBox(height: 18),

                  AuthMethodDivider(text: context.tr('auth.register.or_email')),
                  const SizedBox(height: 18),

                  // Name
                  TextFormField(
                    controller: _nameController,
                    enabled: !busy,
                    decoration: InputDecoration(
                      labelText: context.tr('auth.register.name'),
                      prefixIcon: const Icon(Icons.person_outline),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().length < 3) {
                        return context.tr('auth.register.name_invalid');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // Phone
                  TextFormField(
                    controller: _phoneController,
                    enabled: !busy,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: context.tr('auth.register.phone'),
                      prefixIcon: const Icon(Icons.phone_outlined),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().length < 8) {
                        return context.tr('auth.register.phone_invalid');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // Email
                  TextFormField(
                    controller: _emailController,
                    enabled: !busy,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: context.tr('auth.register.email'),
                      prefixIcon: const Icon(Icons.email_outlined),
                    ),
                    validator: (val) {
                      if (val == null || !val.contains('@')) {
                        return context.tr('auth.register.email_invalid');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // Password
                  TextFormField(
                    controller: _passwordController,
                    enabled: !busy,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: context.tr('auth.register.password'),
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: context.textFaint,
                        ),
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.length < 8) {
                        return context.tr('auth.register.password_invalid');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // Confirm Password
                  TextFormField(
                    controller: _confirmPasswordController,
                    enabled: !busy,
                    obscureText: _obscureConfirm,
                    decoration: InputDecoration(
                      labelText: context.tr('auth.register.confirm'),
                      prefixIcon: const Icon(Icons.lock_reset),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirm
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: context.textFaint,
                        ),
                        onPressed: () => setState(
                          () => _obscureConfirm = !_obscureConfirm,
                        ),
                      ),
                    ),
                    validator: (val) {
                      if (val != _passwordController.text) {
                        return context.tr('auth.register.confirm_mismatch');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Terms Agreement Checkbox
                  CheckboxListTile(
                    value: _agreeToTerms,
                    onChanged: busy
                        ? null
                        : (val) => setState(() => _agreeToTerms = val ?? false),
                    title: Text(
                      context.tr('auth.register.terms'),
                      style: const TextStyle(fontSize: 12),
                    ),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                  ),
                  const SizedBox(height: 20),

                  // Sign Up Button
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: busy ? null : _handleRegister,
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
                              context.tr('auth.register.sign_up_email'),
                              style: const TextStyle(fontSize: 16),
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Login Link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        context.tr('auth.register.have_account'),
                        style: TextStyle(color: context.textMuted),
                      ),
                      TextButton(
                        onPressed: busy
                            ? null
                            : () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const LoginScreen(),
                                  ),
                                );
                              },
                        child: Text(
                          context.tr('auth.register.login'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
