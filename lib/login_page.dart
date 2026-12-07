
import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'signup_page.dart';
import 'main_scaffold.dart';
import 'me_models.dart';
import 'profile/profile_store.dart';
import 'quiz_session.dart';

class LoginPage extends StatefulWidget {
  final AppLanguage language;

  const LoginPage({
    super.key,
    required this.language,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final ProfileStore _store = ProfileStore.instance;

  final TextEditingController _emailController =
  TextEditingController();

  final TextEditingController _passwordController =
  TextEditingController();

  bool _loading = false;
  bool _showPassword = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  // --------------------------------------------------------------
  // LOGIN
  // --------------------------------------------------------------

  Future<void> _login() async {
    if (_loading) return;

    final String email = _emailController.text.trim();
    final String password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showMessage(bi('Please enter your email and password.', '이메일과 비밀번호를 입력해 주세요.', sep: '\n'));
      return;
    }

    if (_store.profile.value.email.isEmpty) {
      _showMessage(
        bi('No saved account was found. Please sign up first.', '저장된 계정이 없어요. 먼저 회원가입을 해 주세요.', sep: '\n'),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final bool authenticated = _store.authenticate(
        email: email,
        password: password,
      );

      if (!mounted) return;

      if (!authenticated) {
        _showMessage(bi('Incorrect email or password.', '이메일 또는 비밀번호가 올바르지 않아요.', sep: '\n'));
        return;
      }
      await QuizSession.instance.loadFor(email);
      // Me page data (calendar events, saved journeys) of this account.
      await loadAccountData();
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => MainScaffold(
            language: widget.language,
          ),
        ),
            (route) => false,
      );
    } catch (error) {
      if (mounted) {
        _showMessage(
          bi('Login failed. Please try again.', '로그인에 실패했어요. 다시 시도해 주세요.', sep: '\n'),
        );
      }

      debugPrint('Login error: $error');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // --------------------------------------------------------------
  // INTERFACE
  // --------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: darkText,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),

      body: ResponsiveLayout(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 24.0,
          ),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              Text(
                bi('Welcome back!', '다시 오신 걸 환영해요!', sep: '\n'),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: darkText,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                bi('Log in to continue your Korea journey.', '로그인하고 한국 여정을 이어가세요.', sep: '\n'),
                style: const TextStyle(
                  fontSize: 14,
                  color: lightText,
                ),
              ),

              const SizedBox(height: 40),

              _buildTextField(
                bi('Email address', '이메일 주소'),
                'you@example.com',
                controller: _emailController,
                keyboard: TextInputType.emailAddress,
              ),

              const SizedBox(height: 20),

              _buildTextField(
                bi('Password', '비밀번호'),
                bi('Enter your password', '비밀번호를 입력하세요'),
                controller: _passwordController,
                isPassword: true,
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 56,

                child: ElevatedButton(
                  onPressed: _loading ? null : _login,

                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),

                  child: _loading
                      ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : Text(
                    bi('Log In', '로그인'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 40),

              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${bi("Don't have an account?", '계정이 없나요?', sep: ' ')} ',
                      style: const TextStyle(color: lightText),
                    ),

                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SignupPage(
                              language: widget.language,
                            ),
                          ),
                        );
                      },

                      child: Text(
                        bi('Sign up', '회원가입'),
                        style: const TextStyle(
                          color: primaryBlue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------
  // TEXT FIELD
  // --------------------------------------------------------------

  Widget _buildTextField(
      String label,
      String hint, {
        required TextEditingController controller,
        TextInputType? keyboard,
        bool isPassword = false,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: darkText,
          ),
        ),

        const SizedBox(height: 8),

        TextField(
          controller: controller,
          keyboardType: keyboard,
          obscureText: isPassword && !_showPassword,
          textInputAction: isPassword
              ? TextInputAction.done
              : TextInputAction.next,
          onSubmitted: isPassword ? (_) => _login() : null,

          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: Colors.black38,
            ),

            suffixIcon: isPassword
                ? IconButton(
              icon: Icon(
                _showPassword
                    ? Icons.visibility_off
                    : Icons.visibility,
              ),
              onPressed: () {
                setState(() {
                  _showPassword = !_showPassword;
                });
              },
            )
                : null,

            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),

            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: borderGray,
              ),
            ),

            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: borderGray,
              ),
            ),

            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: primaryBlue,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
