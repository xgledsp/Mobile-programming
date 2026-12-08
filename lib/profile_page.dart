import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_theme.dart';
import 'login_page.dart';
import 'onboarding.dart';
import 'profile/account_reset.dart';
import 'profile/input_limits.dart';
import 'profile/profile_form.dart';
import 'profile/profile_store.dart';

// ================================================================
// EDIT PROFILE PAGE (opened from Me -> "edit your profile")
// ================================================================
//
//  ┌ Header ......... back, "Edit your profile", subtitle, picture
//  ├ Fields ......... name, email, current / new / confirm password
//  │                  (eye button shows or hides a password)
//  ├ Hint ........... leave new password empty to keep the old one
//  ├ Buttons ........ Save changes, Cancel
//  └ Log out ........ back to the login screen; the account and its
//                     saved data stay on the phone for the next login
//
// Saved on the phone by ProfileStore; passwords only as a hash.
// Closing with unsaved changes asks first.
// Changing the email asks first too: the personal data saved for the
// old email (calendar, journeys, quests, documents, word quiz, Hodu
// chats) is reset.
// ================================================================

class ProfilePage extends StatefulWidget {
  final AppLanguage language;

  const ProfilePage({super.key, this.language = AppLanguage.english});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final ProfileStore _store = ProfileStore.instance;

  late final TextEditingController _name =
      TextEditingController(text: _store.profile.value.name);
  late final TextEditingController _email =
      TextEditingController(text: _store.profile.value.email);
  final TextEditingController _current = TextEditingController();
  final TextEditingController _new = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  // Which password fields show their text (eye button).
  bool _showCurrent = false;
  bool _showNew = false;
  bool _showConfirm = false;

  ProfileFormErrors _errors = const ProfileFormErrors();

  // Fields where the user just tried to type past the limit: red border
  // and "20자를 초과할 수는 없습니다." under them.
  final Set<TextEditingController> _overLimit = {};

  OverLimitCallback _onOverLimit(TextEditingController field) => (bool over) {
        if (over == _overLimit.contains(field)) {
          return;
        }
        setState(() => over ? _overLimit.add(field) : _overLimit.remove(field));
      };

  /// The over-limit warning wins over the error from the last Save.
  String? _errorFor(TextEditingController field, int limit, String? error) =>
      _overLimit.contains(field) ? overLimitMessage(limit, _t) : error;
  bool _saving = false;

  bool get _ko => widget.language == AppLanguage.korean;
  // English mode: "English · 한국어", Korean mode: Korean only.
  String _t(String en, String ko) => _ko ? ko : '$en · $ko';

  bool get _hasPassword => _store.profile.value.hasPassword;

  /// True when something was typed that is not saved yet.
  bool get _isDirty =>
      _name.text != _store.profile.value.name ||
      _email.text != _store.profile.value.email ||
      _current.text.isNotEmpty ||
      _new.text.isNotEmpty ||
      _confirm.text.isNotEmpty;

  @override
  void dispose() {
    for (final TextEditingController c in [_name, _email, _current, _new, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  // ---------------------------------------------------------------- actions

  Future<void> _save() async {
    final ProfileFormErrors errors = validateProfileForm(
      name: _name.text,
      email: _email.text,
      currentPassword: _current.text,
      newPassword: _new.text,
      confirmPassword: _confirm.text,
      hasPassword: _hasPassword,
      isCurrentPasswordRight: _store.checkPassword,
      korean: _ko,
    );
    setState(() => _errors = errors);
    if (!errors.isEmpty) {
      return;
    }
    if (!_isDirty) {
      _showSnack(_t('No changes to save', '저장할 변경 내용이 없어요'));
      return;
    }

    final String oldEmail = _store.profile.value.email;
    final bool resetsData = emailChangeResetsData(oldEmail, _email.text);
    if (resetsData && !await _confirmEmailChange()) {
      return;
    }
    if (!mounted) {
      return;
    }

    setState(() => _saving = true);
    await _store.save(
      name: _name.text,
      email: _email.text,
      // Validation above guarantees a valid new password when any
      // password field was filled in.
      newPassword: _new.text.isEmpty ? null : _new.text,
    );
    if (resetsData) {
      await resetDataAfterEmailChange(
          oldEmail: oldEmail, newEmail: _store.profile.value.email);
    }
    if (!mounted) {
      return;
    }
    final bool passwordChanged = _new.text.isNotEmpty;
    _showSnack(passwordChanged
        ? _t('Profile and password saved', '프로필과 비밀번호를 저장했어요')
        : _t('Profile saved', '프로필을 저장했어요'));
    Navigator.of(context).pop(true);
  }

  /// "Changing your email resets your saved data. Change it anyway?"
  Future<bool> _confirmEmailChange() async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        icon: Icon(Icons.warning_amber_rounded, color: Colors.orange.shade700),
        title: Text(_t('Change your email?', '이메일을 변경할까요?')),
        content: Text(_t(
          'If you change your email, the personal data saved so far '
              '(calendar plans, saved journeys, quests, documents, word quiz '
              'and culture quiz results and Hodu chats) will be reset. Change it anyway?',
          '이메일을 변경하면 지금까지 저장된 개인 데이터(캘린더 일정, 저장한 여정, '
              '퀘스트, 서류, 단어 퀴즈 기록, 문화 퀴즈 기록, 호두 채팅 기록)가 초기화됩니다. '
              '그래도 바꿀까요?',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(_t('Cancel', '취소')),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            child: Text(_t('Change and reset', '변경하고 초기화')),
          ),
        ],
      ),
    );
    return ok == true;
  }

  void _showSnack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  /// Log out: asks first, then goes back to the start screen with the
  /// login page on top. Nothing is deleted: the profile and every
  /// per-account store stay saved, and logging in again loads them.
  Future<void> _logout() async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(_t('Log out?', '로그아웃할까요?')),
        content: Text(_t(
          'Your saved data stays on this phone. Log in again to see it.',
          '저장된 정보는 그대로 남아 있어요. 다시 로그인하면 볼 수 있어요.',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(_t('Cancel', '취소')),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            child: Text(_t('Log out', '로그아웃')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) {
      return;
    }
    final NavigatorState navigator = Navigator.of(context);
    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const OnboardingPage()),
      (Route<dynamic> route) => false,
    );
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => LoginPage(language: widget.language)),
    );
  }

  /// Cancel / back: asks before throwing away unsaved changes.
  Future<void> _close() async {
    if (!_isDirty) {
      Navigator.of(context).pop(false);
      return;
    }
    final bool? discard = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(_t('Discard changes?', '변경 내용을 버릴까요?')),
        content: Text(_t('Your changes have not been saved.', '변경한 내용이 저장되지 않았어요.')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(_t('Keep editing', '계속 수정')),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(_t('Discard', '버리기')),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      Navigator.of(context).pop(false);
    }
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) {
          _close();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: ResponsiveLayout(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              children: [
                _buildHeader(),
                const SizedBox(height: 20),
                _field(
                  label: _t('Your name', '이름'),
                  controller: _name,
                  error: _errorFor(_name, maxNameLength, _errors.name),
                  keyboard: TextInputType.name,
                  formatters: [OverLimitLengthFormatter(maxNameLength, _onOverLimit(_name))],
                ),
                _field(
                  label: _t('Email address', '이메일 주소'),
                  controller: _email,
                  error: _errorFor(_email, maxEmailLocalLength, _errors.email),
                  keyboard: TextInputType.emailAddress,
                  formatters: [OverLimitEmailFormatter(_onOverLimit(_email))],
                ),
                const SizedBox(height: 8),
                _passwordField(
                  label: _t('Current password', '현재 비밀번호'),
                  controller: _current,
                  error: _errors.currentPassword,
                  visible: _showCurrent,
                  onToggle: () => setState(() => _showCurrent = !_showCurrent),
                  hint: _hasPassword
                      ? _t('Enter your current password', '현재 비밀번호 입력')
                      : _t('No password set yet', '아직 비밀번호가 없어요'),
                  enabled: _hasPassword,
                ),
                _passwordField(
                  label: _t('New password', '새 비밀번호'),
                  controller: _new,
                  error: _errorFor(_new, maxPasswordLength, _errors.newPassword),
                  visible: _showNew,
                  onToggle: () => setState(() => _showNew = !_showNew),
                  hint: _t('Enter a new password (8-20 characters)', '새 비밀번호 입력 (8~20자)'),
                  formatters: [OverLimitLengthFormatter(maxPasswordLength, _onOverLimit(_new))],
                ),
                _passwordField(
                  label: _t('Confirm new password', '새 비밀번호 확인'),
                  controller: _confirm,
                  error: _errorFor(_confirm, maxPasswordLength, _errors.confirmPassword),
                  visible: _showConfirm,
                  onToggle: () => setState(() => _showConfirm = !_showConfirm),
                  hint: _t('Re-enter your new password', '새 비밀번호 다시 입력'),
                  formatters: [OverLimitLengthFormatter(maxPasswordLength, _onOverLimit(_confirm))],
                ),
                Text(
                  _t('Leave the new password fields blank to keep your current password.',
                      '현재 비밀번호를 유지하려면 새 비밀번호 칸을 비워 두세요.'),
                  style: const TextStyle(fontSize: 12, height: 1.4, color: lightText),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                          )
                        : Text(_t('Save changes', '변경 내용 저장'),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: _saving ? null : _close,
                    child: Text(_t('Cancel', '취소'),
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700, color: primaryBlue)),
                  ),
                ),
                const SizedBox(height: 24),
                const Divider(color: borderGray),
                const SizedBox(height: 16),
                SizedBox(
                  height: 54,
                  child: OutlinedButton.icon(
                    onPressed: _saving ? null : _logout,
                    icon: const Icon(Icons.logout),
                    label: Text(_t('Log out', '로그아웃'),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                      side: BorderSide(color: Colors.red.shade300),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
              icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: darkText),
              onPressed: _close,
            ),
            const Spacer(),
            // Placeholder for the Korea illustration from Figma.
            const CircleAvatar(
              radius: 36,
              backgroundColor: softBlue,
              child: Icon(Icons.location_city, size: 36, color: primaryBlue),
            ),
          ],
        ),
        Text(
          _t('Edit your profile', '프로필 수정'),
          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: darkText),
        ),
        const SizedBox(height: 6),
        Text(
          _t('Keep your account details up to date.', '계정 정보를 최신으로 유지하세요.'),
          style: const TextStyle(fontSize: 15, color: lightText),
        ),
      ],
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: lightText)),
      );

  InputDecoration _decoration({String? hint, String? error, Widget? suffix}) {
    OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: lightText),
      errorText: error,
      errorMaxLines: 2,
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      border: border(borderGray),
      enabledBorder: border(borderGray),
      disabledBorder: border(borderGray),
      focusedBorder: border(primaryBlue, 1.5),
      errorBorder: border(Colors.red.shade400),
      focusedErrorBorder: border(Colors.red.shade400, 1.5),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required String? error,
    TextInputType? keyboard,
    List<TextInputFormatter> formatters = const [],
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label),
          TextField(
            controller: controller,
            keyboardType: keyboard,
            inputFormatters: formatters,
            textInputAction: TextInputAction.next,
            style: const TextStyle(fontSize: 16, color: darkText),
            decoration: _decoration(error: error),
          ),
        ],
      ),
    );
  }

  Widget _passwordField({
    required String label,
    required TextEditingController controller,
    required String? error,
    required bool visible,
    required VoidCallback onToggle,
    required String hint,
    bool enabled = true,
    List<TextInputFormatter> formatters = const [],
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label),
          TextField(
            controller: controller,
            enabled: enabled,
            obscureText: !visible,
            autocorrect: false,
            enableSuggestions: false,
            inputFormatters: formatters,
            textInputAction: TextInputAction.next,
            style: const TextStyle(fontSize: 16, color: darkText),
            decoration: _decoration(
              hint: hint,
              error: error,
              suffix: enabled
                  ? IconButton(
                      tooltip: visible
                          ? _t('Hide password', '비밀번호 숨기기')
                          : _t('Show password', '비밀번호 보기'),
                      icon: Icon(
                        visible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        color: lightText,
                      ),
                      onPressed: onToggle,
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
