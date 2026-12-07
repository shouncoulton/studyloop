import 'package:go_router/go_router.dart';

import '../features/cards/card_form_screen.dart';
import '../features/cards/deck_detail_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/decks/deck_list_screen.dart';
import '../features/stats/stats_screen.dart';
import '../features/study/study_screen.dart';
import 'app_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/dashboard',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AppShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(
              path: '/dashboard',
              builder: (context, state) => const DashboardScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/decks',
            builder: (context, state) => const DeckListScreen(),
            routes: [
              GoRoute(
                path: ':deckId',
                builder: (context, state) => DeckDetailScreen(
                    deckId: state.pathParameters['deckId']!),
                routes: [
                  GoRoute(
                    path: 'cards/new',
                    builder: (context, state) => CardFormScreen(
                        deckId: state.pathParameters['deckId']!),
                  ),
                  GoRoute(
                    path: 'study',
                    builder: (context, state) => StudyScreen(
                        deckId: state.pathParameters['deckId']!),
                  ),
                  GoRoute(
                    path: 'cards/:cardId/edit',
                    builder: (context, state) => CardFormScreen(
                      deckId: state.pathParameters['deckId']!,
                      cardId: state.pathParameters['cardId'],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
              path: '/stats',
              builder: (context, state) => const StatsScreen()),
        ]),
      ],
    ),
    GoRoute(
      path: '/study',
      builder: (context, state) => const StudyScreen(deckId: null),
    ),
  ],
);
