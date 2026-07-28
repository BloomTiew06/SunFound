import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../widgets/app_text_field.dart';

/// Account creation (FR-01) with full validation (FR-10), matching the
/// Figma sign-up frame: bold heading, labelled outlined fields, a terms
/// row and a full-width blue Create Account button.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _studentIdCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _busy = false;
  bool _agreed = false;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _nameCtrl.dispose();
    _studentIdCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please agree to the Terms and Conditions'),
        ),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final result = await context.read<AuthProvider>().register(
        fullName: _nameCtrl.text,
        studentId: _studentIdCtrl.text,
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
      if (!mounted) return;
      switch (result) {
        case RegisterResult.success:
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Account created — you can now log in'),
            ),
          );
        case RegisterResult.emailTaken:
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('An account with this e-mail already exists'),
            ),
          );
        case RegisterResult.failure:
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Registration failed — please try again'),
            ),
          );
      } 
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Sign up',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Create an account to get started',
                      style: TextStyle(color: AppColors.textGrey),
                    ),
                    const SizedBox(height: 22),
                    AppTextField(
                      controller: _nameCtrl,
                      label: 'Name',
                      hint: 'Your full name',
                      validator: (v) => (v == null || v.trim().length < 3)
                          ? 'Please enter your full name'
                          : null,
                    ),
                    AppTextField(
                      controller: _studentIdCtrl,
                      label: 'Student ID',
                      hint: 'e.g. 21012345',
                      validator: (v) => (v == null || v.trim().length < 5)
                          ? 'Please enter your Sunway student ID'
                          : null,
                    ),
                    AppTextField(
                      controller: _emailCtrl,
                      label: 'Email Address',
                      hint: 'example@email.com',
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) =>
                          (v == null || !_emailPattern.hasMatch(v.trim()))
                          ? 'Please enter a valid e-mail address'
                          : null,
                    ),
                    AppTextField(
                      controller: _passwordCtrl,
                      label: 'Password',
                      hint: 'Create a password',
                      obscureText: true,
                      validator: (v) => (v == null || v.length < 6)
                          ? 'Password must be at least 6 characters'
                          : null,
                    ),
                    AppTextField(
                      controller: _confirmCtrl,
                      label: 'Confirm password',
                      hint: 'Confirm password',
                      obscureText: true,
                      validator: (v) => (v != _passwordCtrl.text)
                          ? 'Passwords do not match'
                          : null,
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: _agreed,
                          onChanged: (v) =>
                              setState(() => _agreed = v ?? false),
                        ),
                        const Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(top: 12),
                            child: Text(
                              "I've read and agree with the Terms and "
                              'Conditions and the Privacy Policy.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textGrey,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: Text(_busy ? 'Creating…' : 'Create Account'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Already a member? ',
                          style: TextStyle(
                            color: AppColors.textGrey,
                            fontSize: 13,
                          ),
                        ),
                        GestureDetector(
                          onTap: _busy ? null : () => Navigator.pop(context),
                          child: const Text(
                            'Login Now',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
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
      ),
    );
  }
}
