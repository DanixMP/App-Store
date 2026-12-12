import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/classroom.dart';
import '../data/session.dart';
import '../features/admin/admin_screen.dart';
import '../features/apps/apps_screen.dart';
import '../features/apps/project_screen.dart';
import '../features/auth/auth_layout.dart';
import '../features/auth/registration_screen.dart';
import '../features/auth/sign_in_screen.dart';
import '../features/auth/welcome_screen.dart';
import '../features/chat/chat_screen.dart';
import '../features/home/home_screen.dart';
import '../features/home/progress_screen.dart';
import '../features/profile/about_screen.dart';
import '../features/profile/edit_profile_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/profile/settings_screen.dart';
import '../features/publish/publish_screen.dart';
import '../widgets/classroom_shell.dart';
import '../widgets/controls.dart';
import '../widgets/layout.dart';
import 'localization.dart';
import 'page_transitions.dart';
import 'theme.dart';

const _onboardingCompleteKey = 'classdrop.onboardingComplete';

final routerProvider = Provider<GoRouter>((ref) {
  final preferences = ref.read(preferencesProvider);
  var onboardingComplete = preferences.getBool(_onboardingCompleteKey) ?? false;
  final sessionChanges = ValueNotifier(ref.read(sessionProvider));
  ref.listen(sessionProvider, (_, session) => sessionChanges.value = session);

  Future<void> finishWelcome(BuildContext context, String? destination) async {
    if (!onboardingComplete) {
      try {
        await preferences.setBool(_onboardingCompleteKey, true);
      } catch (_) {
        // Let users continue in this launch if local storage is unavailable.
      }
      onboardingComplete = true;
    }
    if (!context.mounted || ModalRoute.isCurrentOf(context) == false) return;

    if (destination == null && context.canPop()) {
      context.pop();
    } else {
      Router.neglect(context, () => context.go(destination ?? '/home'));
    }
  }

  final router = GoRouter(
    initialLocation: '/home',
    refreshListenable: sessionChanges,
    redirect: (context, state) {
      final path = state.matchedLocation;
      if (path == '/welcome') {
        return onboardingComplete ? _welcomeDestination(state.uri) : null;
      }
      if (!onboardingComplete) {
        return Uri(
          path: '/welcome',
          queryParameters: {'next': state.uri.toString()},
        ).toString();
      }

      final signingIn =
          path == '/login' ||
          path == '/forgot-password' ||
          path.startsWith('/register');
      final session = ref.read(sessionProvider);
      if (session.isLoading || session.hasError) {
        return path == '/starting' || signingIn
            ? null
            : Uri(
                path: '/starting',
                queryParameters: {'next': state.uri.toString()},
              ).toString();
      }
      final account = session.value;
      if (account == null) return signingIn ? null : '/login';
      if (path == '/starting') {
        return _classroomPath(state.uri.queryParameters['next']);
      }
      final adminPage = path == '/admin' || path.startsWith('/admin/');
      if (signingIn) return '/home';
      if ((adminPage || path == '/professor') && !account.isStaff) {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', redirect: (_, _) => '/home'),
      GoRoute(
        path: '/welcome',
        pageBuilder: (context, state) {
          final destination = _welcomeDestination(state.uri);
          final welcome = Builder(
            builder: (context) => WelcomeScreen(
              onFinish: () => finishWelcome(context, destination),
            ),
          );
          return destination == null
              ? _authTransitionPage(context, state.pageKey, welcome)
              : _authPage(context, _AuthStage.welcome, welcome);
        },
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, _) =>
            _authPage(context, _AuthStage.signIn, const SignInScreen()),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const RecoveryHelpScreen(),
      ),
      GoRoute(path: '/register', redirect: (_, _) => '/register/account'),
      for (final step in RegistrationStep.values)
        GoRoute(
          path: '/register/${step.name}',
          pageBuilder: (context, _) => _authPage(
            context,
            _AuthStage.registration,
            RegistrationScreen(step: step),
          ),
        ),
      GoRoute(
        path: '/starting',
        pageBuilder: (context, _) =>
            _authPage(context, _AuthStage.session, const _SessionStatus()),
      ),
      StatefulShellRoute(
        builder: (_, _, navigation) => ClassroomShell(navigation: navigation),
        navigatorContainerBuilder: (_, navigation, children) =>
            SlidingBranchContainer(
              index: navigation.currentIndex,
              children: children,
            ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const _ClassroomGate(child: HomeScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/apps',
                builder: (_, state) => _ClassroomGate(
                  child: AppsScreen(
                    focusSearch: state.uri.queryParameters['search'] == '1',
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/publish',
                builder: (_, _) => const _ClassroomGate(child: PublishScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/chats',
                builder: (_, _) => const _ClassroomGate(child: ChatScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const _ClassroomGate(
                  requiresClass: false,
                  child: ProfileScreen(),
                ),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (_, _) => const _ClassroomGate(
                      requiresClass: false,
                      child: EditProfileScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'settings',
                    builder: (_, _) => const SettingsScreen(),
                    routes: [
                      GoRoute(
                        path: 'about',
                        builder: (_, _) => const AboutScreen(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin',
                builder: (_, _) => const AdminScreen(),
                routes: [
                  GoRoute(
                    path: 'apps/:id',
                    builder: (_, state) => AdminSubmissionScreen(
                      id: int.tryParse(state.pathParameters['id']!),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      ShellRoute(
        builder: (_, _, child) => _ClassroomGate(child: child),
        routes: [
          GoRoute(
            path: '/apps/:id',
            builder: (_, state) =>
                ProjectScreen(id: int.tryParse(state.pathParameters['id']!)),
            routes: [
              GoRoute(
                path: 'edit',
                builder: (_, state) =>
                    PublishScreen(projectId: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: '/users/:id',
            builder: (_, state) =>
                ProfileScreen(memberId: state.pathParameters['id']!),
          ),
          GoRoute(path: '/progress', builder: (_, _) => const ProgressScreen()),
          GoRoute(
            path: '/professor',
            builder: (_, _) => const ProfessorScreen(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: PageList(
        children: [
          EmptyState(
            icon: Icons.link_off,
            title: context.l10n.pageUnavailable,
            message: context.l10n.invalidAddress,
            action: ClassDropButton(
              onPressed: () => context.go('/home'),
              label: context.l10n.goHome,
            ),
          ),
        ],
      ),
    ),
  );
  ref.onDispose(() {
    router.dispose();
    sessionChanges.dispose();
  });
  return router;
});

enum _AuthStage { welcome, session, registration, signIn }

Page<void> _authPage(BuildContext context, _AuthStage stage, Widget child) {
  // Reuse the page for form changes so slides can overlap and registration
  // retains its field controllers between steps.
  return _authTransitionPage(
    context,
    const ValueKey('auth'),
    ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: AuthSlideSwitcher(index: stage.index, child: child),
    ),
  );
}

Page<void> _authTransitionPage(
  BuildContext context,
  LocalKey key,
  Widget child,
) {
  final duration = MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 300);
  return CustomTransitionPage<void>(
    key: key,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      return SharedAxisTransition(
        animation: reduceMotion ? kAlwaysCompleteAnimation : animation,
        secondaryAnimation: reduceMotion
            ? kAlwaysDismissedAnimation
            : secondaryAnimation,
        transitionType: SharedAxisTransitionType.vertical,
        fillColor: Theme.of(context).scaffoldBackgroundColor,
        child: child,
      );
    },
  );
}

String? _welcomeDestination(Uri location) {
  final next = location.queryParameters['next'];
  if (next == null) return null;
  final uri = Uri.tryParse(next);
  if (uri == null ||
      uri.hasScheme ||
      uri.hasAuthority ||
      !uri.path.startsWith('/') ||
      uri.pathSegments.isEmpty ||
      uri.pathSegments.first.toLowerCase() == 'welcome') {
    return '/home';
  }
  return uri.toString();
}

String _classroomPath(String? next) {
  final uri = next == null ? null : Uri.tryParse(next);
  if (uri == null ||
      uri.hasScheme ||
      uri.hasAuthority ||
      uri.pathSegments.isEmpty) {
    return '/home';
  }
  const roots = {
    'home',
    'apps',
    'publish',
    'chats',
    'profile',
    'users',
    'progress',
    'professor',
    'admin',
  };
  return uri.path.startsWith('/') && roots.contains(uri.pathSegments.first)
      ? uri.toString()
      : '/home';
}

class _SessionStatus extends ConsumerWidget {
  const _SessionStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return AccessStatusScreen(
      title: session.hasError
          ? context.l10n.sessionUnavailable
          : context.l10n.checkSession,
      error: session.error,
      retry: () => ref.invalidate(sessionProvider),
    );
  }
}

class _ClassroomGate extends ConsumerWidget {
  const _ClassroomGate({required this.child, this.requiresClass = true});

  final Widget child;
  final bool requiresClass;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewer = ref.watch(sessionProvider).value;
    final l = context.l10n;
    if (requiresClass && viewer != null && viewer.classId == null) {
      return Scaffold(
        appBar: const ClassroomHeader(search: false),
        body: PageList(
          children: [
            EmptyState(
              icon: Icons.school_outlined,
              title: l.adminNoActiveClass,
              message: l.adminClassRequired,
              action: viewer.isStaff
                  ? ClassDropButton(
                      onPressed: () => context.go('/admin'),
                      label: l.adminPanel,
                    )
                  : null,
            ),
          ],
        ),
      );
    }
    final classroom = ref.watch(classroomStoreProvider);
    if (classroom.hasValue && !classroom.isLoading) {
      return KeyedSubtree(
        key: ValueKey((viewer?.id, viewer?.classId)),
        child: child,
      );
    }
    return AccessStatusScreen(
      title: classroom.hasError
          ? context.l10n.classroomUnavailable
          : context.l10n.openClassroom,
      error: classroom.error,
      retry: () => ref.invalidate(classroomStoreProvider),
    );
  }
}
