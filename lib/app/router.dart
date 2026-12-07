import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/providers.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/auth/splash_screen.dart';
import '../features/cards/card_form_screen.dart';
import '../features/cards/deck_detail_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/decks/deck_list_screen.dart';
import '../features/stats/stats_screen.dart';
import '../features/study/study_screen.dart';
import 'app_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authStateProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final location = state.matchedLocation;

      if (auth.isLoading) return location == '/splash' ? null : '/splash';

      final loggedIn = auth.value != null;
      final onAuthPage = location == '/login' || location == '/register';

      if (!loggedIn) return onAuthPage ? null : '/login';
      if (onAuthPage || location == '/splash') return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(
        path: '/study',
        builder: (_, _) => const StudyScreen(deckId: null),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/dashboard',
                builder: (_, _) => const DashboardScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/decks',
              builder: (_, _) => const DeckListScreen(),
              routes: [
                GoRoute(
                  path: ':deckId',
                  builder: (_, state) => DeckDetailScreen(
                      deckId: state.pathParameters['deckId']!),
                  routes: [
                    GoRoute(
                      path: 'cards/new',
                      builder: (_, state) => CardFormScreen(
                          deckId: state.pathParameters['deckId']!),
                    ),
                    GoRoute(
                      path: 'cards/:cardId/edit',
                      builder: (_, state) => CardFormScreen(
                        deckId: state.pathParameters['deckId']!,
                        cardId: state.pathParameters['cardId'],
                      ),
                    ),
                    GoRoute(
                      path: 'study',
                      builder: (_, state) => StudyScreen(
                          deckId: state.pathParameters['deckId']!),
                    ),
                  ],
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/stats', builder: (_, _) => const StatsScreen()),
          ]),
        ],
      ),
    ],
  );
});
