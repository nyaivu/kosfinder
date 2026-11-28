import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'owner_kos_list_screen.dart';

/// Halaman login dan pendaftaran akun Pemilik Kos.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isRegisterMode = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = context.read<AuthProvider>();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    final ok = _isRegisterMode
        ? await authProvider.signUp(email: email, password: password)
        : await authProvider.signIn(email: email, password: password);

    if (!mounted || !ok) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => const OwnerKosListScreen(),
      ),
    );
  }

  void _toggleMode() {
    context.read<AuthProvider>().clearMessages();
    setState(() {
      _isRegisterMode = !_isRegisterMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = _isRegisterMode ? 'Daftar Pemilik Kos' : 'Login Pemilik Kos';
    final submitLabel = _isRegisterMode ? 'Daftar' : 'Login';
    final switchLabel = _isRegisterMode
        ? 'Sudah punya akun? Login'
        : 'Belum punya akun? Daftar';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty || !text.contains('@')) {
                        return 'Masukkan email yang valid.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Kata Sandi',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if ((value ?? '').length < 6) {
                        return 'Kata sandi minimal 6 karakter.';
                      }
                      return null;
                    },
                  ),
                  if (authProvider.errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      authProvider.errorMessage!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  if (authProvider.infoMessage != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      authProvider.infoMessage!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: authProvider.isLoading ? null : _submit,
                    child: authProvider.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(submitLabel),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: authProvider.isLoading ? null : _toggleMode,
                    child: Text(switchLabel),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
