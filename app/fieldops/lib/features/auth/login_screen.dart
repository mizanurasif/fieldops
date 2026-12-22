import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/core/router/route_names.dart';
import 'package:fieldops/features/auth/auth_controller.dart';
import 'package:fieldops/features/auth/auth_validators.dart';
import 'package:fieldops/features/auth/widgets/auth_fields.dart';
import 'package:fieldops/features/auth/widgets/auth_form_layout.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    final ok = await ref
        .read(authControllerProvider.notifier)
        .login(email: _email.text.trim(), password: _password.text);
    if (!mounted) return;

    // On success the router's redirect opens the user's home screen.
    if (!ok) {
      // Show the API's message, e.g. "Wrong email or password".
      var message = 'Login failed. Please try again.';
      final error = ref.read(authControllerProvider).error;
      if (error is AppException) {
        message = error.message;
      }
      _showMessage(message);
    }
  }

  void _forgotPassword() {
    // TODO(auth): the API has no password-reset endpoint yet.
    _showMessage('Password reset is not available yet.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;

    return AuthFormLayout(
      formKey: _formKey,
      children: [
        EmailField(controller: _email),
        const SizedBox(height: 16),
        PasswordField(
          controller: _password,
          validator: validateLoginPassword,
          autofillHint: AutofillHints.password,
          onSubmitted: _login,
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: isLoading ? null : _login,
          child: const Text('Log in'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: isLoading
              ? null
              : () => context.pushNamed(RouteNames.register),
          child: const Text('Registration'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: isLoading ? null : _forgotPassword,
          child: const Text('Forgot password?'),
        ),
      ],
    );
  }
}
