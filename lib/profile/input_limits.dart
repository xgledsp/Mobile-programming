import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'profile_form.dart';

// ================================================================
// TYPING LIMITS (Signup + Edit profile)
// ================================================================
//
// Name and passwords stop at their limit; the email stops at
// [maxEmailLocalLength] characters before the @. When the user tries to
// type past a limit, [onOverLimit] gets true, and the page shows a red
// border with [overLimitMessage] under the field. The next edit that
// stays inside the limit sends false and the warning goes away.
// ================================================================

typedef OverLimitCallback = void Function(bool overLimit);

/// "You cannot enter more than 20 characters." under the field.
String overLimitMessage(int limit, String Function(String en, String ko) t) =>
    t('You cannot enter more than $limit characters.', '$limit자를 초과할 수는 없습니다.');

/// Keeps the text at [maxLength] characters and reports a try to go past it.
class OverLimitLengthFormatter extends TextInputFormatter {
  OverLimitLengthFormatter(this.maxLength, this.onOverLimit)
      : _limit = LengthLimitingTextInputFormatter(maxLength);

  final int maxLength;
  final OverLimitCallback onOverLimit;
  final LengthLimitingTextInputFormatter _limit;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    onOverLimit(newValue.text.characters.length > maxLength);
    return _limit.formatEditUpdate(oldValue, newValue);
  }
}

/// Keeps the part before the @ at [maxEmailLocalLength] characters and
/// reports a try to go past it.
class OverLimitEmailFormatter extends TextInputFormatter {
  OverLimitEmailFormatter(this.onOverLimit);

  final OverLimitCallback onOverLimit;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final bool tooLong = emailLocalPart(newValue.text).length > maxEmailLocalLength;
    final bool wasTooLong = emailLocalPart(oldValue.text).length > maxEmailLocalLength;
    if (tooLong && !wasTooLong) {
      onOverLimit(true);
      return oldValue;
    }
    onOverLimit(tooLong);
    return newValue;
  }
}
