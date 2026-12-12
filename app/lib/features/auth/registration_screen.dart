import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api.dart';
import '../../core/localization.dart';
import '../../data/session.dart';
import '../../widgets/controls.dart';
import '../../widgets/layout.dart';
import 'auth_layout.dart';

enum RegistrationStep { account, details, recovery }

typedef _ClassChoice = ({int id, String name});

final _classesProvider = FutureProvider.autoDispose<List<_ClassChoice>>((
  ref,
) async {
  final response = await ref
      .watch(apiClientProvider)
      .get<List<dynamic>>('classes');
  return [
    for (final item in response.data!)
      (id: item['id'] as int, name: item['name'] as String),
  ];
}, retry: (_, _) => null);

class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({super.key, required this.step});

  final RegistrationStep step;

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  var _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _studentId = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  final _phonePattern = RegExp(r'^\+?[0-9]{8,15}$');
  final _studentIdPattern = RegExp(r'^[0-9]{1,24}$');

  RegistrationStep _furthest = RegistrationStep.account;
  int? _classId;
  bool _busy = false;
  bool _showFieldErrors = false;
  bool _checking = false;
  bool? _available;
  Object? _error;
  Timer? _check;

  String get _name => _username.text.trim().toLowerCase();
  String get _phoneNumber =>
      latinDigits(_phone.text).replaceAll(RegExp(r'[\s()-]'), '');
  bool get _allowed => widget.step.index <= _furthest.index;

  bool _isShowing(RegistrationStep step) =>
      mounted &&
      GoRouter.of(context).state.fullPath == '/register/${step.name}';

  @override
  void initState() {
    super.initState();
    _checkRoute();
  }

  @override
  void didUpdateWidget(RegistrationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.step != widget.step) {
      _form = GlobalKey<FormState>();
      _showFieldErrors = false;
      _checkRoute();
    }
  }

  void _checkRoute() {
    if (_allowed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isShowing(widget.step) && !_allowed) {
        context.replace('/register/account');
      }
    });
  }

  @override
  void dispose() {
    _check?.cancel();
    for (final controller in [
      _username,
      _password,
      _confirm,
      _first,
      _last,
      _studentId,
      _email,
      _phone,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _go(RegistrationStep step, {Object? error}) {
    FocusScope.of(context).unfocus();
    setState(() => _error = error);
    context.go('/register/${step.name}');
  }

  void _back() {
    final step = _allowed ? widget.step : RegistrationStep.account;
    if (step == RegistrationStep.account) {
      FocusScope.of(context).unfocus();
      context.go('/login');
    } else {
      _go(RegistrationStep.values[step.index - 1]);
    }
  }

  void _usernameChanged(String _) {
    _check?.cancel();
    setState(() {
      _furthest = RegistrationStep.account;
      _checking = false;
      _available = null;
      _error = null;
    });
    final name = _name;
    if (classroomUsername.hasMatch(name)) {
      _check = Timer(const Duration(milliseconds: 450), () async {
        setState(() => _checking = true);
        try {
          final available = await _checkName(name);
          if (mounted && name == _name) setState(() => _available = available);
        } catch (_) {
          // On continue a failed check gets a visible error and can be retried.
        } finally {
          if (mounted && name == _name) setState(() => _checking = false);
        }
      });
    }
  }

  void _credentialsChanged(String _) {
    _furthest = RegistrationStep.account;
  }

  Future<bool> _checkName(String name) async {
    final response = await ref
        .read(apiClientProvider)
        .get<Map<String, dynamic>>(
          'auth/username-available',
          queryParameters: {'u': name},
        );
    return response.data?['available'] == true;
  }

  Future<void> _submit(RegistrationStep step) async {
    if (_busy || !_allowed || !_isShowing(step)) return;
    if (_form.currentState?.validate() != true) {
      setState(() => _showFieldErrors = true);
      return;
    }
    _check?.cancel();
    FocusScope.of(context).unfocus();

    if (step == RegistrationStep.details) {
      _furthest = RegistrationStep.recovery;
      _go(RegistrationStep.recovery);
      return;
    }

    if (step == RegistrationStep.recovery &&
        _email.text.trim().isEmpty &&
        _phoneNumber.isEmpty) {
      setState(() => _error = _RecoveryRequired());
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (step == RegistrationStep.account) {
        final available = _available ?? await _checkName(_name);
        if (!_isShowing(step)) return;
        setState(() => _available = available);
        if (!available) {
          _form.currentState?.validate();
          return;
        }
        _furthest = RegistrationStep.details;
        _go(RegistrationStep.details);
      } else {
        await ref.read(sessionProvider.notifier).register({
          'username': _name,
          'password': _password.text,
          'first_name': _first.text.trim(),
          'last_name': _last.text.trim(),
          'student_id': latinDigits(_studentId.text.trim()),
          'class_id': _classId,
          'recovery_email': _email.text.trim(),
          'recovery_phone': _phoneNumber,
        });
        TextInput.finishAutofillContext(shouldSave: true);
      }
    } catch (error) {
      if (!_isShowing(step)) return;
      switch (apiErrorCode(error)) {
        case 'username_taken':
          _available = false;
          _furthest = RegistrationStep.account;
          _go(RegistrationStep.account, error: error);
        case 'class_unavailable' || 'student_id_taken':
          if (apiErrorCode(error) == 'class_unavailable') _classId = null;
          _furthest = RegistrationStep.details;
          _go(RegistrationStep.details, error: error);
        default:
          setState(() => _error = error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final step = _allowed ? widget.step : RegistrationStep.account;
    final (title, description) = switch (step) {
      RegistrationStep.account => (l.accountStep, l.accountStepDescription),
      RegistrationStep.details => (l.detailsStep, l.detailsStepDescription),
      RegistrationStep.recovery => (l.recoveryStep, l.recoveryStepDescription),
    };
    final classes = step == RegistrationStep.details
        ? ref.watch(_classesProvider)
        : null;
    final form = Form(
      key: _form,
      autovalidateMode: _showFieldErrors
          ? AutovalidateMode.always
          : AutovalidateMode.disabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          ...switch (step) {
            RegistrationStep.account => _accountFields(l),
            RegistrationStep.details => _detailsFields(l, classes!),
            RegistrationStep.recovery => _recoveryFields(l),
          },
          if (_error case final error?)
            FormNotice(
              error is _RecoveryRequired
                  ? l.recoveryRequired
                  : apiErrorMessage(context, error),
            ),
          ClassDropButton(
            onPressed:
                _busy || (classes != null && classes.value?.isNotEmpty != true)
                ? null
                : () => _submit(step),
            trailingIcon: step == RegistrationStep.recovery
                ? Icons.check
                : Icons.arrow_forward,
            label: _busy
                ? l.loading
                : (step == RegistrationStep.recovery
                      ? l.createAccount
                      : l.nextStep),
          ),
        ],
      ),
    );
    return AutofillGroup(
      onDisposeAction: AutofillContextAction.cancel,
      child: AuthLayout(
        title: title,
        description: description,
        step: step.index + 1,
        back: _busy ? null : _back,
        child: AuthSlideSwitcher(index: step.index, child: form),
      ),
    );
  }

  List<Widget> _accountFields(AppLocalizations l) => [
    AuthModeSwitch(registering: true, busy: _busy),
    TextFormField(
      controller: _username,
      enabled: !_busy,
      textDirection: TextDirection.ltr,
      textInputAction: TextInputAction.next,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: const [AutofillHints.newUsername],
      onChanged: _usernameChanged,
      decoration: InputDecoration(labelText: l.username, errorMaxLines: 2),
      validator: (_) => !classroomUsername.hasMatch(_name)
          ? l.usernameFormat
          : (_available == false ? l.usernameTaken : null),
    ),
    if (_checking || _available != null)
      Semantics(
        liveRegion: true,
        child: Text(
          _checking
              ? l.checkingUsername
              : (_available! ? l.usernameAvailable : l.usernameTaken),
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: _available == false
                ? Theme.of(context).colorScheme.error
                : Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    PasswordField(
      controller: _password,
      label: l.password,
      hint: AutofillHints.newPassword,
      enabled: !_busy,
      next: true,
      onChanged: _credentialsChanged,
      validator: (value) {
        final length = value?.runes.length ?? 0;
        return length < 8 || length > 128 ? l.passwordLength : null;
      },
    ),
    PasswordField(
      controller: _confirm,
      label: l.confirmPassword,
      hint: AutofillHints.newPassword,
      enabled: !_busy,
      onChanged: _credentialsChanged,
      submit: () => _submit(RegistrationStep.account),
      validator: (value) => value != _password.text ? l.passwordMismatch : null,
    ),
  ];

  Widget _nameField(
    TextEditingController controller,
    String label,
    String hint,
    String error,
  ) => TextFormField(
    controller: controller,
    textDirection: contentDirection(
      controller.text,
      Directionality.of(context),
    ),
    textCapitalization: TextCapitalization.words,
    textInputAction: TextInputAction.next,
    autofillHints: [hint],
    inputFormatters: [LengthLimitingTextInputFormatter(60)],
    onChanged: (_) => setState(() => _furthest = RegistrationStep.details),
    decoration: InputDecoration(labelText: label, errorMaxLines: 2),
    validator: (value) => (value ?? '').trim().isEmpty ? error : null,
  );

  List<Widget> _detailsFields(
    AppLocalizations l,
    AsyncValue<List<_ClassChoice>> classes,
  ) => [
    LayoutBuilder(
      builder: (context, limits) {
        final given = _nameField(
          _first,
          l.firstName,
          AutofillHints.givenName,
          l.firstNameRequired,
        );
        final family = _nameField(
          _last,
          l.lastName,
          AutofillHints.familyName,
          l.lastNameRequired,
        );
        return limits.maxWidth >= 268 &&
                MediaQuery.textScalerOf(context).scale(15) < 20
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Expanded(child: given),
                  Expanded(child: family),
                ],
              )
            : Column(spacing: 14, children: [given, family]);
      },
    ),
    TextFormField(
      controller: _studentId,
      textDirection: TextDirection.ltr,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩]')),
        LengthLimitingTextInputFormatter(24),
      ],
      onChanged: (_) => _furthest = RegistrationStep.details,
      decoration: InputDecoration(labelText: l.studentId, errorMaxLines: 2),
      validator: (value) => _studentIdPattern.hasMatch(latinDigits(value ?? ''))
          ? null
          : l.studentIdFormat,
    ),
    classes.when(
      loading: () => ClassDropProgressBar(label: l.loading),
      error: (error, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormNotice(apiErrorMessage(context, error)),
          ClassDropButton.text(
            onPressed: () => ref.invalidate(_classesProvider),
            label: l.refreshClasses,
          ),
        ],
      ),
      data: (choices) => choices.isEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.emptyClasses,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(l.emptyClassesHelp),
                ClassDropButton.text(
                  onPressed: () => ref.invalidate(_classesProvider),
                  label: l.refreshClasses,
                ),
              ],
            )
          : _classPicker(l, choices),
    ),
  ];

  Widget _classPicker(AppLocalizations l, List<_ClassChoice> choices) =>
      FormField<int>(
        initialValue: choices.any((item) => item.id == _classId)
            ? _classId
            : null,
        validator: (id) =>
            choices.any((item) => item.id == id) ? null : l.classRequired,
        builder: (field) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.chooseClass, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            RadioGroup<int>(
              groupValue: field.value,
              onChanged: (value) {
                _classId = value;
                _furthest = RegistrationStep.details;
                field.didChange(value);
              },
              child: Column(
                spacing: 6,
                children: [
                  for (final choice in choices)
                    RadioListTile<int>(
                      value: choice.id,
                      selected: field.value == choice.id,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: field.value == choice.id
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
                      selectedTileColor: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerLow,
                      title: Text(
                        choice.name,
                        textDirection: contentDirection(choice.name),
                      ),
                      controlAffinity: ListTileControlAffinity.trailing,
                    ),
                ],
              ),
            ),
            if (field.errorText case final error?) ...[
              const SizedBox(height: 8),
              FormNotice(error),
            ],
          ],
        ),
      );

  List<Widget> _recoveryFields(AppLocalizations l) => [
    TextFormField(
      controller: _email,
      enabled: !_busy,
      textDirection: TextDirection.ltr,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.email],
      autocorrect: false,
      inputFormatters: [LengthLimitingTextInputFormatter(254)],
      decoration: InputDecoration(labelText: l.recoveryEmail, errorMaxLines: 2),
      validator: (value) {
        final email = (value ?? '').trim();
        return email.isEmpty || _emailPattern.hasMatch(email)
            ? null
            : l.emailFormat;
      },
    ),
    TextFormField(
      controller: _phone,
      enabled: !_busy,
      textDirection: TextDirection.ltr,
      keyboardType: TextInputType.phone,
      autofillHints: const [AutofillHints.telephoneNumber],
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => _submit(RegistrationStep.recovery),
      inputFormatters: [LengthLimitingTextInputFormatter(40)],
      decoration: InputDecoration(labelText: l.recoveryPhone, errorMaxLines: 2),
      validator: (_) =>
          _phoneNumber.isEmpty || _phonePattern.hasMatch(_phoneNumber)
          ? null
          : l.phoneFormat,
    ),
  ];
}

class _RecoveryRequired {}
