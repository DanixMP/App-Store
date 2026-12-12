import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:moon_design/moon_design.dart';

import '../../core/api.dart';
import '../../core/localization.dart';
import '../../widgets/controls.dart';
import '../../widgets/layout.dart';

class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.description,
    required this.child,
    this.back,
    this.footer,
    this.step,
  });

  final String title;
  final String description;
  final Widget child;
  final VoidCallback? back;
  final Widget? footer;
  final int? step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l = context.l10n;
    final currentStep = step;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: back == null ? null : BackButton(onPressed: back),
        actions: const [LanguageMenu(), SizedBox(width: 12)],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, limits) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (limits.maxHeight - 36).clamp(0, double.infinity),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Center(child: ClassDropMark(size: 56)),
                      const SizedBox(height: 15),
                      if (currentStep != null) ...[
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            l.stepCount(l.number(currentStep), l.number(3)),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      Semantics(
                        container: true,
                        header: true,
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: limits.maxWidth >= 600
                              ? theme.textTheme.displayLarge
                              : theme.textTheme.headlineMedium,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        description,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (currentStep != null) ...[
                        ExcludeSemantics(
                          child: Row(
                            spacing: 5,
                            children: [
                              for (var index = 1; index <= 3; index++)
                                Expanded(
                                  child: Container(
                                    height: 4,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(4),
                                      color: index <= currentStep
                                          ? colors.primary
                                          : colors.surfaceContainerHighest,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Card(
                        semanticContainer: false,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: child,
                        ),
                      ),
                      if (footer != null) ...[
                        const SizedBox(height: 10),
                        Center(child: footer),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AuthSlideSwitcher extends StatefulWidget {
  const AuthSlideSwitcher({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<AuthSlideSwitcher> createState() => _AuthSlideSwitcherState();
}

class _AuthSlideSwitcherState extends State<AuthSlideSwitcher> {
  Key _activeKey = UniqueKey();
  bool _reverse = false;

  @override
  void didUpdateWidget(AuthSlideSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _reverse = widget.index < oldWidget.index;
      _activeKey = UniqueKey();
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final direction = Directionality.of(context) == TextDirection.rtl ? -1 : 1;

    return ClipRect(
      child: PageTransitionSwitcher(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 300),
        reverse: _reverse,
        layoutBuilder: (entries) =>
            Stack(alignment: Alignment.topCenter, children: entries),
        transitionBuilder: (child, primary, secondary) {
          final active = child.key == _activeKey;
          return AnimatedBuilder(
            animation: Listenable.merge([primary, secondary]),
            child: child,
            builder: (context, content) {
              final enter = Curves.fastOutSlowIn.transform(primary.value);
              final exit = Curves.fastOutSlowIn.transform(secondary.value);
              final offset = reduceMotion ? 0.0 : (1.0 - enter - exit) * 0.16;
              final opacity = reduceMotion
                  ? (active ? 1.0 : 0.0)
                  : enter * (1.0 - exit);
              return IgnorePointer(
                ignoring: !active || opacity == 0,
                child: ExcludeFocus(
                  excluding: !active,
                  child: ExcludeSemantics(
                    excluding: !active,
                    child: FractionalTranslation(
                      translation: Offset(offset * direction, 0),
                      child: Opacity(opacity: opacity, child: content),
                    ),
                  ),
                ),
              );
            },
          );
        },
        child: KeyedSubtree(key: _activeKey, child: widget.child),
      ),
    );
  }
}

class AuthModeSwitch extends StatelessWidget {
  const AuthModeSwitch({
    super.key,
    this.registering = false,
    this.busy = false,
  });

  final bool registering;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.surfaceContainerHigh,
        shape: MoonSquircleBorder(
          borderRadius: MoonSquircleBorderRadius(cornerRadius: 16),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            for (final (active, label, path) in [
              (registering, l.createAccount, '/register/account'),
              (!registering, l.signIn, '/login'),
            ])
              Expanded(
                child: active
                    ? ClassDropButton(
                        label: label,
                        selected: true,
                        onPressed: busy ? null : () {},
                      )
                    : ClassDropButton.text(
                        label: label,
                        selected: false,
                        onPressed: busy
                            ? null
                            : () {
                                FocusScope.of(context).unfocus();
                                context.go(path);
                              },
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.validator,
    this.next = false,
    this.enabled = true,
    this.onChanged,
    this.submit,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final FormFieldValidator<String> validator;
  final bool next;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final VoidCallback? submit;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return TextFormField(
      controller: widget.controller,
      enabled: widget.enabled,
      obscureText: !_visible,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: [widget.hint],
      textDirection: TextDirection.ltr,
      textInputAction: widget.next
          ? TextInputAction.next
          : TextInputAction.done,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.submit == null ? null : (_) => widget.submit!(),
      decoration: InputDecoration(
        labelText: widget.label,
        errorMaxLines: 2,
        suffixIcon: IconButton(
          tooltip: _visible ? l.hidePassword : l.showPassword,
          onPressed: widget.enabled
              ? () => setState(() => _visible = !_visible)
              : null,
          icon: Icon(
            _visible
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
          ),
        ),
      ),
      validator: widget.validator,
    );
  }
}

class AccessStatusScreen extends StatelessWidget {
  const AccessStatusScreen({
    super.key,
    required this.title,
    this.error,
    this.retry,
  });

  final String title;
  final Object? error;
  final VoidCallback? retry;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      automaticallyImplyLeading: false,
      actions: const [LanguageMenu(), SizedBox(width: 12)],
    ),
    body: Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ClassDropMark(size: 52),
                const SizedBox(height: 18),
                if (error == null) ...[
                  const CircularProgressIndicator(),
                  const SizedBox(height: 12),
                  Semantics(liveRegion: true, child: Text(title)),
                ] else
                  EmptyState(
                    icon: Icons.cloud_off_outlined,
                    title: title,
                    message: apiErrorMessage(context, error!),
                    action: ClassDropButton(
                      onPressed: retry,
                      label: context.l10n.retry,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
