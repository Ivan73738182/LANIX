import 'constants.dart';

/// Проверки полей формы. Возвращают текст ошибки или null, если всё в порядке.
abstract final class Validators {
  static String? name(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Введите имя';
    if (v.length > kMaxNameLength) {
      return 'Имя — не больше $kMaxNameLength символов';
    }
    return null;
  }

  static String? className(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Укажите класс';
    if (v.length > 10) return 'Класс — не больше 10 символов';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.length < kMinPasswordLength) {
      return 'Пароль — минимум $kMinPasswordLength символов';
    }
    if (v.length > kMaxPasswordLength) {
      return 'Пароль — не больше $kMaxPasswordLength символов';
    }
    return null;
  }

  static String? repeatPassword(String? password, String? repeat) {
    if ((repeat ?? '') != (password ?? '')) return 'Пароли не совпадают';
    return null;
  }
}
