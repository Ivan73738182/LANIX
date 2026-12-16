import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/colors.dart';
import '../../app/providers.dart';
import '../../core/constants.dart';
import '../../core/validators.dart';

const _classes = ['5А', '5Б', '6А', '7А', '8Б', '9А', '10А', '11Б'];
const _otherClass = 'Свой';

/// Регистрация локального профиля. Вход по паролю и QR — на следующих этапах.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _customClass = TextEditingController();
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  String _classChoice = '9А';
  bool _agree = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _customClass.dispose();
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  String get _className =>
      _classChoice == _otherClass ? _customClass.text.trim() : _classChoice;

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    if (!_agree) {
      setState(() => _error = 'Чтобы зарегистрироваться, примите правила');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(profileRepositoryProvider).createProfile(
            name: _name.text.trim(),
            className: _className,
            password: _password.text,
          );
      ref.invalidate(currentProfileProvider); // корневой экран сам откроет главный
    } catch (_) {
      setState(() {
        _busy = false;
        _error = 'Не удалось сохранить профиль на устройстве';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 16),
                  const Icon(Icons.school, size: 72, color: LanixColors.accent),
                  const SizedBox(height: 12),
                  const Text(
                    kAppName,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: LanixColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Общайся. Делись. Решай вместе.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: LanixColors.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Работает без интернета',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: LanixColors.online),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: LanixColors.card,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Регистрация',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: LanixColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _name,
                            maxLength: kMaxNameLength,
                            decoration:
                                const InputDecoration(labelText: 'Ваше имя'),
                            validator: Validators.name,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Класс',
                            style: TextStyle(color: LanixColors.textSecondary),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final c in [..._classes, _otherClass])
                                ChoiceChip(
                                  label: Text(c),
                                  selected: _classChoice == c,
                                  onSelected: (_) =>
                                      setState(() => _classChoice = c),
                                ),
                            ],
                          ),
                          if (_classChoice == _otherClass) ...[
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _customClass,
                              maxLength: 10,
                              decoration: const InputDecoration(
                                labelText: 'Свой класс, например 9Г',
                              ),
                              validator: Validators.className,
                            ),
                          ],
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _password,
                            obscureText: true,
                            maxLength: kMaxPasswordLength,
                            decoration: const InputDecoration(
                              labelText: 'Придумайте пароль',
                            ),
                            validator: Validators.password,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _repeat,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Повторите пароль',
                            ),
                            validator: (v) =>
                                Validators.repeatPassword(_password.text, v),
                          ),
                          CheckboxListTile(
                            value: _agree,
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: const Text(
                              'Я согласен с правилами использования приложения',
                            ),
                            onChanged: (v) => setState(() => _agree = v ?? false),
                          ),
                          if (_error != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                _error!,
                                style: const TextStyle(color: LanixColors.error),
                              ),
                            ),
                          FilledButton.icon(
                            onPressed: _busy ? null : _submit,
                            icon: _busy
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.person_add_alt_1),
                            label: const Text('Зарегистрироваться'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
