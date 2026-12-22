import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/core/router/route_names.dart';
import 'package:fieldops/features/auth/auth_controller.dart';
import 'package:fieldops/features/auth/auth_validators.dart';
import 'package:fieldops/features/auth/widgets/auth_fields.dart';
import 'package:fieldops/features/auth/widgets/auth_form_layout.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _userName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _userName.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    final ok = await ref
        .read(authControllerProvider.notifier)
        .register(
          name: _userName.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
        );
    if (!mounted) return;

    // On success the router's redirect opens the employee home screen.
    if (!ok) {
      // Show the API's message, e.g. "This email is already registered".
      var message = 'Registration failed. Please try again.';
      final error = ref.read(authControllerProvider).error;
      if (error is AppException) {
        message = error.message;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;

    return AuthFormLayout(
      formKey: _formKey,
      children: [
        TextFormField(
          controller: _userName,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          validator: validateUserName,
          decoration: const InputDecoration(
            labelText: 'Username',
            prefixIcon: Icon(Icons.person_outline),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        EmailField(controller: _email),
        const SizedBox(height: 16),
        PasswordField(
          controller: _password,
          validator: validateNewPassword,
          autofillHint: AutofillHints.newPassword,
          onSubmitted: _register,
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: isLoading ? null : _register,
          child: const Text('Register'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: isLoading ? null : () => context.goNamed(RouteNames.login),
          child: const Text('Already have an account? Log in'),
        ),
      ],
    );
  }
}
