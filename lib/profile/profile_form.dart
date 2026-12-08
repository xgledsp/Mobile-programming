// ================================================================
// PROFILE FORM CHECKS
// ================================================================
//
// A plain function (no widgets), so every rule can be unit-tested.
//
//   name     -> required, max 20 characters
//   email    -> required, checked by emailFormatError():
//               local@domain.tld with exactly one @, no spaces anywhere,
//               only letters, digits and . _ + - before the @, no dot at
//               the start or end of that part and no '..',
//               max 20 characters before the @
//   password -> checked as soon as ANY password field has text:
//               a new password is needed (typing only the current one
//               is not enough), 8 to 20 characters, both new fields
//               equal, and the current password must be right (if set)
// ================================================================

class ProfileFormErrors {
  final String? name;
  final String? email;
  final String? currentPassword;
  final String? newPassword;
  final String? confirmPassword;

  const ProfileFormErrors({
    this.name,
    this.email,
    this.currentPassword,
    this.newPassword,
    this.confirmPassword,
  });

  bool get isEmpty =>
      name == null &&
      email == null &&
      currentPassword == null &&
      newPassword == null &&
      confirmPassword == null;
}

const int maxNameLength = 20;
const int maxEmailLocalLength = 20; // characters before the @
const int minPasswordLength = 8;
const int maxPasswordLength = 20;

final RegExp _emailLocalChars = RegExp(r'^[A-Za-z0-9._+-]+$');
final RegExp _emailDomain =
    RegExp(r'^([A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?\.)+[A-Za-z]{2,}$');

/// The part of [email] before the first @ (all of it while there is no @).
String emailLocalPart(String email) {
  final int at = email.indexOf('@');
  return at < 0 ? email : email.substring(0, at);
}

/// Checks the shape of a non-empty email; null when it is fine.
/// [t] turns the English and Korean text into the shown message.
/// Used by the Edit profile page and the Signup page.
String? emailFormatError(String email, String Function(String en, String ko) t) {
  if (RegExp(r'\s').hasMatch(email)) {
    return t('An email address cannot contain spaces', '이메일에는 공백을 넣을 수 없어요');
  }
  if ('@'.allMatches(email).length > 1) {
    return t('Use only one @', '@는 한 개만 쓸 수 있어요');
  }
  final int at = email.indexOf('@');
  if (at <= 0 || at == email.length - 1) {
    return t('This email address does not look right', '이메일 형식이 올바르지 않아요');
  }
  final String local = email.substring(0, at);
  final String domain = email.substring(at + 1);
  if (!_emailLocalChars.hasMatch(local)) {
    return t('Before the @, use only letters, numbers and . _ + -',
        '@ 앞에는 영문, 숫자와 . _ + - 만 쓸 수 있어요');
  }
  if (local.startsWith('.') || local.endsWith('.') || local.contains('..')) {
    return t('Before the @, a dot cannot come first, last or twice in a row',
        '@ 앞부분의 맨 앞이나 맨 뒤에 점(.)을 쓰거나 점을 연속으로 쓸 수 없어요');
  }
  if (local.length > maxEmailLocalLength) {
    return t('Use at most $maxEmailLocalLength characters before the @',
        '@ 앞부분은 $maxEmailLocalLength자 이하로 입력해 주세요');
  }
  if (!_emailDomain.hasMatch(domain)) {
    return t('After the @, use a domain like example.com',
        '@ 뒤에는 example.com 같은 도메인을 입력해 주세요');
  }
  return null;
}

/// True when the user started a password change: text in any of the
/// three password fields. Typing only the current password also counts,
/// so it is never silently ignored.
bool wantsNewPassword(String currentPassword, String newPassword, String confirmPassword) =>
    currentPassword.isNotEmpty || newPassword.isNotEmpty || confirmPassword.isNotEmpty;

ProfileFormErrors validateProfileForm({
  required String name,
  required String email,
  required String currentPassword,
  required String newPassword,
  required String confirmPassword,
  required bool hasPassword,
  required bool Function(String) isCurrentPasswordRight,
  bool korean = false,
}) {
  // English mode: "English · 한국어", Korean mode: Korean only.
  String t(String en, String ko) => korean ? ko : '$en · $ko';

  String? nameError;
  if (name.trim().isEmpty) {
    nameError = t('Please enter your name', '이름을 입력해 주세요');
  } else if (name.trim().length > maxNameLength) {
    nameError = t('Use at most $maxNameLength characters', '$maxNameLength자 이하로 입력해 주세요');
  }

  String? emailError;
  if (email.trim().isEmpty) {
    emailError = t('Please enter your email', '이메일을 입력해 주세요');
  } else {
    emailError = emailFormatError(email, t);
  }

  String? currentError;
  String? newError;
  String? confirmError;
  if (wantsNewPassword(currentPassword, newPassword, confirmPassword)) {
    if (newPassword.isEmpty) {
      newError = t('Enter a new password, or clear the current password field',
          '새 비밀번호를 입력하거나, 현재 비밀번호 칸을 비워 주세요');
    } else if (newPassword.length < minPasswordLength) {
      newError = t('Use at least $minPasswordLength characters',
          '$minPasswordLength자 이상 입력해 주세요');
    } else if (newPassword.length > maxPasswordLength) {
      newError = t('Use at most $maxPasswordLength characters',
          '$maxPasswordLength자 이하로 입력해 주세요');
    }
    if (confirmPassword != newPassword) {
      confirmError = t("The new passwords don't match", '새 비밀번호가 서로 달라요');
    }
    if (hasPassword) {
      if (currentPassword.isEmpty) {
        currentError = t('Enter your current password to change it',
            '비밀번호를 바꾸려면 현재 비밀번호를 입력해 주세요');
      } else if (!isCurrentPasswordRight(currentPassword)) {
        currentError = t('The current password is not correct', '현재 비밀번호가 틀렸어요');
      }
    }
  }

  return ProfileFormErrors(
    name: nameError,
    email: emailError,
    currentPassword: currentError,
    newPassword: newError,
    confirmPassword: confirmError,
  );
}
