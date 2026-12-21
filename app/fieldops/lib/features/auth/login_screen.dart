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

    if (ok) {
      // Until login returns a user with a role, pick the role by hand.
      context.goNamed(RouteNames.rolePicker);
    } else {
      _showMessage('Login failed. Please try again.');
    }
  }

  Future<void> _forgotPassword() async {
    await ref
        .read(authControllerProvider.notifier)
        .forgotPassword(email: _email.text.trim());
    if (!mounted) return;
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
