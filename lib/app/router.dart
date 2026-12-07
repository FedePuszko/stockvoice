import 'package:go_router/go_router.dart';

import '../features/backup/presentation/backup_screen.dart';
import '../features/categories/presentation/places_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/movements/presentation/history_screen.dart';
import '../features/products/presentation/home_screen.dart';

final appRouter = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/history',
      builder: (context, state) => const HistoryScreen(),
    ),
    GoRoute(
      path: '/places',
      builder: (context, state) => const PlacesScreen(),
    ),
    GoRoute(
      path: '/dashboard',
      builder: (context, state) => const DashboardScreen(),
    ),
    GoRoute(
      path: '/backup',
      builder: (context, state) => const BackupScreen(),
    ),
  ],
);