
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_theme.dart';
import 'main_scaffold.dart';
import 'me_models.dart';
import 'profile/input_limits.dart';
import 'profile/profile_form.dart';
import 'profile/profile_store.dart';
import 'quiz_session.dart';

class SignupPage extends StatefulWidget {
  final AppLanguage language;

  const SignupPage({
    super.key,
    required this.language,
  });

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final ProfileStore _store = ProfileStore.instance;

  final TextEditingController _nameController =
  TextEditingController();

  final TextEditingController _emailController =
  TextEditingController();

  final TextEditingController _passwordController =
  TextEditingController();

  final TextEditingController _confirmController =
  TextEditingController();

  bool _agreed = false;
  bool _creating = false;
  bool _showPassword = false;
  bool _showConfirmPassword = false;

  // Fields where the user just tried to type past the limit: red border
  // and "20자를 초과할 수는 없습니다." under them.
  final Set<TextEditingController> _overLimit = {};

  OverLimitCallback _onOverLimit(TextEditingController field) => (bool over) {
        if (over == _overLimit.contains(field)) return;
        setState(() => over ? _overLimit.add(field) : _overLimit.remove(field));
      };

  String? _overLimitError(TextEditingController field, int limit) =>
      _overLimit.contains(field) ? overLimitMessage(limit, bi) : null;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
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
  // CREATE ACCOUNT
  // --------------------------------------------------------------

  Future<void> _createAccount() async {
    if (_creating) return;

    final String name = _nameController.text.trim();
    // Not trimmed: spaces anywhere in the email are refused below.
    final String email = _emailController.text;
    final String password = _passwordController.text;
    final String confirmation = _confirmController.text;

    // Name validation.
    if (name.isEmpty) {
      _showMessage(bi('Please enter your name.', '이름을 입력해 주세요.', sep: '\n'));
      return;
    }

    if (name.length > maxNameLength) {
      _showMessage(bi('Your name must be $maxNameLength characters or fewer.', '이름은 $maxNameLength자 이하로 입력해 주세요.', sep: '\n'));
      return;
    }

    // Email validation (same rules as the Edit profile page).
    if (email.trim().isEmpty) {
      _showMessage(bi('Please enter your email.', '이메일을 입력해 주세요.', sep: '\n'));
      return;
    }

    final String? emailError =
        emailFormatError(email, (String en, String ko) => bi(en, ko, sep: '\n'));
    if (emailError != null) {
      _showMessage(emailError);
      return;
    }

    // Password validation.
    if (password.length < minPasswordLength || password.length > maxPasswordLength) {
      _showMessage(
        bi('Your password must be $minPasswordLength to $maxPasswordLength characters.', '비밀번호는 $minPasswordLength자 이상 $maxPasswordLength자 이하여야 해요.', sep: '\n'),
      );
      return;
    }

    if (confirmation != password) {
      _showMessage(bi('Your passwords do not match.', '비밀번호가 일치하지 않아요.', sep: '\n'));
      return;
    }

    // Terms and conditions.
    if (!_agreed) {
      _showMessage(
        bi('Please agree to the Terms of Service and Privacy Policy.', '이용약관과 개인정보 처리방침에 동의해 주세요.', sep: '\n'),
      );
      return;
    }

    // One local account per device.
    if (_store.hasAccount) {
      _showMessage(
        bi('An account already exists on this device. Please log in.', '이 기기에는 이미 계정이 있어요. 로그인해 주세요.', sep: '\n'),
      );
      return;
    }

    setState(() => _creating = true);

    try {
      final bool created = await _store.createAccount(
        name: name,
        email: email,
        password: password,
      );

      if (!mounted) return;

      if (!created) {
        _showMessage(
          bi('An account already exists. Please log in.', '이미 계정이 있어요. 로그인해 주세요.', sep: '\n'),
        );
        return;
      }
      await QuizSession.instance.loadFor(email);
      // Me page data (calendar events, saved journeys) of this account.
      await loadAccountData();
      if (!mounted) return;

      // Account is saved successfully.
      // Enter the application.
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
          bi('Could not create your account. Please try again.', '계정을 만들지 못했어요. 다시 시도해 주세요.', sep: '\n'),
        );
      }

      debugPrint('Signup error: $error');
    } finally {
      if (mounted) {
        setState(() => _creating = false);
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
                bi('Create your account', '계정 만들기', sep: '\n'),
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: darkText,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                bi("Let's get you settled in Korea.", '한국 생활 정착을 도와드릴게요.', sep: '\n'),
                style: const TextStyle(
                  fontSize: 14,
                  color: lightText,
                ),
              ),

              const SizedBox(height: 30),

              _buildTextField(
                bi('Your name', '이름'),
                langOnly('Sarah Chen', '홍길동'),
                controller: _nameController,
                keyboard: TextInputType.name,
                formatters: [OverLimitLengthFormatter(maxNameLength, _onOverLimit(_nameController))],
                errorText: _overLimitError(_nameController, maxNameLength),
              ),

              const SizedBox(height: 16),

              _buildTextField(
                bi('Email address', '이메일 주소'),
                'you@example.com',
                controller: _emailController,
                keyboard: TextInputType.emailAddress,
                formatters: [OverLimitEmailFormatter(_onOverLimit(_emailController))],
                errorText: _overLimitError(_emailController, maxEmailLocalLength),
              ),

              const SizedBox(height: 16),

              _buildTextField(
                bi('Password', '비밀번호'),
                bi('Create a password (8-20 characters)', '비밀번호를 만들어 주세요 (8~20자)'),
                controller: _passwordController,
                isPassword: true,
                formatters: [
                  OverLimitLengthFormatter(maxPasswordLength, _onOverLimit(_passwordController))
                ],
                errorText: _overLimitError(_passwordController, maxPasswordLength),
                visible: _showPassword,
                onToggle: () {
                  setState(() {
                    _showPassword = !_showPassword;
                  });
                },
              ),

              const SizedBox(height: 16),

              _buildTextField(
                bi('Confirm password', '비밀번호 확인'),
                bi('Re-enter your password', '비밀번호를 다시 입력하세요'),
                controller: _confirmController,
                isPassword: true,
                formatters: [
                  OverLimitLengthFormatter(maxPasswordLength, _onOverLimit(_confirmController))
                ],
                errorText: _overLimitError(_confirmController, maxPasswordLength),
                visible: _showConfirmPassword,
                onToggle: () {
                  setState(() {
                    _showConfirmPassword =
                    !_showConfirmPassword;
                  });
                },
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  Checkbox(
                    value: _agreed,

                    onChanged: (bool? value) {
                      setState(() {
                        _agreed = value ?? false;
                      });
                    },

                    activeColor: primaryBlue,
                  ),

                  Expanded(
                    child: Text(
                      bi('I agree to the Terms of Service and Privacy Policy', '이용약관 및 개인정보 처리방침에 동의합니다', sep: '\n'),
                      style: const TextStyle(
                        fontSize: 12,
                        color: lightText,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 56,

                child: ElevatedButton(
                  onPressed: _creating
                      ? null
                      : _createAccount,

                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                    primaryBlue.withOpacity(0.35),
                    disabledForegroundColor: Colors.white,

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),

                  child: _creating
                      ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : Text(
                    bi('Create account', '계정 만들기'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${bi('Already have an account?', '이미 계정이 있나요?', sep: ' ')} ',
                      style: const TextStyle(color: lightText),
                    ),

                    GestureDetector(
                      onTap: () => Navigator.pop(context),

                      child: Text(
                        bi('Log In', '로그인'),
                        style: const TextStyle(
                          color: primaryBlue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),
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
        bool visible = false,
        VoidCallback? onToggle,
        List<TextInputFormatter> formatters = const [],
        String? errorText,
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
          obscureText: isPassword && !visible,
          inputFormatters: formatters,

          textInputAction: TextInputAction.next,

          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: Colors.black38,
            ),

            errorText: errorText,
            errorMaxLines: 2,

            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.red.shade400),
            ),

            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.red.shade400, width: 2),
            ),

            suffixIcon: isPassword
                ? IconButton(
              icon: Icon(
                visible
                    ? Icons.visibility_off
                    : Icons.visibility,
              ),
              onPressed: onToggle,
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
