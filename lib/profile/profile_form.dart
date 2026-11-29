// ================================================================
// PROFILE FORM CHECKS
// ================================================================
//
// A plain function (no widgets), so every rule can be unit-tested.
//
//   name     -> required, max 40 characters
//   email    -> required, must look like name@domain.xx
//   password -> only checked when the user types a new one:
//               at least 8 characters, both new fields equal, and the
//               current password must be right (if one is set)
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

const int maxNameLength = 40;
const int minPasswordLength = 8;

final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');

/// True when the user wants to change the password.
bool wantsNewPassword(String newPassword, String confirmPassword) =>
    newPassword.isNotEmpty || confirmPassword.isNotEmpty;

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
  String t(String en, String ko) => korean ? ko : en;

  String? nameError;
  if (name.trim().isEmpty) {
    nameError = t('Please enter your name', '이름을 입력해 주세요');
  } else if (name.trim().length > maxNameLength) {
    nameError = t('Use at most $maxNameLength characters', '$maxNameLength자 이하로 입력해 주세요');
  }

  String? emailError;
  if (email.trim().isEmpty) {
    emailError = t('Please enter your email', '이메일을 입력해 주세요');
  } else if (!_emailPattern.hasMatch(email.trim())) {
    emailError = t('This email address does not look right', '이메일 형식이 올바르지 않아요');
  }

  String? currentError;
  String? newError;
  String? confirmError;
  if (wantsNewPassword(newPassword, confirmPassword)) {
    if (newPassword.length < minPasswordLength) {
      newError = t('Use at least $minPasswordLength characters',
          '$minPasswordLength자 이상 입력해 주세요');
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
