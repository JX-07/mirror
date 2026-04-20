import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kakitravel/core/services/auth_service.dart';

class ForgetPassword extends StatefulWidget {
  const ForgetPassword({super.key});

  @override
  State<ForgetPassword> createState() => _ForgetPasswordState();
}

class _ForgetPasswordState extends State<ForgetPassword> {
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController emailCtrl = TextEditingController();
  bool _isLoading = false;
  // Note: _authService is kept to avoid changing your structure,
  // but we won't call any DB methods.
  final AuthService _authService = AuthService();

  @override
  void dispose() {
    emailCtrl.dispose();
    super.dispose();
  }

  // New method to handle the fake reset flow
  void _handleFakeReset() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    // Simulate a network delay (1.5 seconds)
    await Future.delayed(const Duration(milliseconds: 1500));

    if (mounted) {
      setState(() => _isLoading = false);

      // 1. Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reset link sent! Please check your inbox.'),
          backgroundColor: Colors.green,
        ),
      );

      // 2. Return to login page
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          leading: TextButton(
            onPressed: () => context.pop(),
            child: const Icon(Icons.chevron_left_rounded, size: 28),
          ),
        ),
        extendBodyBehindAppBar: true,
        body: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: SizedBox(
              height: MediaQuery.of(context).size.height,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 30.0, vertical: 10.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 26,
                  children: [
                    Container(
                        alignment: Alignment.bottomCenter,
                        child: Image.asset('assets/images/logo.webp', width: 150, height: 150)
                    ),
                    Column(
                      children: [
                        Text('Forgot Password?', style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 8),
                        Text(
                          'No worries! Enter your email below to receive a reset link.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                    TextFormField(
                      controller: emailCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Email',
                        prefixIcon: Icon(Icons.email_rounded),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Required field';
                        if (!value.contains('@')) return 'Invalid email';
                        return null;
                      },
                      autovalidateMode: AutovalidateMode.onUnfocus,
                      textInputAction: TextInputAction.done,
                    ),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _handleFakeReset, // Connected to logic
                        child: _isLoading
                            ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)
                        )
                            : const Text('Send Reset Link'),
                      ),
                    ),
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