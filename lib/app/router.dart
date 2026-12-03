import 'package:go_router/go_router.dart';

import '../features/dashboard/dashboard_screen.dart';
import '../features/decks/deck_list_screen.dart';
import '../features/stats/stats_screen.dart';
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
              builder: (context, state) => const DeckListScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
              path: '/stats',
              builder: (context, state) => const StatsScreen()),
        ]),
      ],
    ),
  ],
);
