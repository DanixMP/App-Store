import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api.dart';
import '../../core/localization.dart';
import '../../data/session.dart';
import '../../widgets/controls.dart';
import 'auth_layout.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _showFieldErrors = false;
  Object? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_form.currentState!.validate()) {
      setState(() => _showFieldErrors = true);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(sessionProvider.notifier)
          .signIn(_username.text.trim().toLowerCase(), _password.text);
      TextInput.finishAutofillContext(shouldSave: true);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AuthLayout(
      title: l.welcomeTitle,
      description: l.welcomeDescription,
      footer: ClassDropButton.text(
        onPressed: _busy ? null : () => context.push('/welcome'),
        label: l.howItWorks,
      ),
      child: AutofillGroup(
        onDisposeAction: AutofillContextAction.cancel,
        child: Form(
          key: _form,
          autovalidateMode: _showFieldErrors
              ? AutovalidateMode.always
              : AutovalidateMode.disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthModeSwitch(busy: _busy),
              const SizedBox(height: 20),
              TextFormField(
                controller: _username,
                enabled: !_busy,
                autofillHints: const [AutofillHints.username],
                autocorrect: false,
                enableSuggestions: false,
                textDirection: TextDirection.ltr,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l.username,
                  errorMaxLines: 2,
                ),
                validator: (value) {
                  final name = (value ?? '').trim().toLowerCase();
                  if (name.isEmpty) return l.usernameRequired;
                  return classroomUsername.hasMatch(name)
                      ? null
                      : l.usernameFormat;
                },
              ),
              const SizedBox(height: 14),
              PasswordField(
                controller: _password,
                label: l.password,
                hint: AutofillHints.password,
                enabled: !_busy,
                submit: _submit,
                validator: (value) =>
                    value == null || value.isEmpty ? l.passwordRequired : null,
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: ClassDropButton.text(
                  onPressed: _busy
                      ? null
                      : () => context.push('/forgot-password'),
                  label: l.forgotPassword,
                ),
              ),
              if (_error case final error?) ...[
                FormNotice(apiErrorMessage(context, error)),
                const SizedBox(height: 12),
              ],
              ClassDropButton(
                onPressed: _busy ? null : _submit,
                label: _busy ? l.loading : l.signIn,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RecoveryHelpScreen extends StatelessWidget {
  const RecoveryHelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    void signIn() => context.canPop() ? context.pop() : context.go('/login');
    return AuthLayout(
      title: l.forgotPassword,
      description: l.recoveryHelp,
      back: signIn,
      child: ClassDropButton(onPressed: signIn, label: l.backToSignIn),
    );
  }
}
