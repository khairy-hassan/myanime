import 'package:go_router/go_router.dart';

import 'pages/fav_page.dart';
import 'pages/home_page.dart';
import 'pages/login_page.dart';
import 'services/auth_service.dart';

class AppRoutes {
  AppRoutes._();

  static const login = '/login';
  static const home = '/home';
  static const favourites = '/fav';
}

/// Home and Favourites are normal GoRoutes (no ShellRoute) for Part C.
final router = GoRouter(
  initialLocation: AppRoutes.home,
  redirect: (context, state) {
    final loggedIn = AuthService.isLoggedIn;
    final atLogin = state.matchedLocation == AppRoutes.login;
    if (!loggedIn && !atLogin) return AppRoutes.login;
    if (loggedIn && atLogin) return AppRoutes.home;
    return null;
  },
  routes: [
    GoRoute(path: AppRoutes.login, builder: (context, state) => const LoginPage()),
    GoRoute(path: AppRoutes.home, builder: (context, state) => const HomePage()),
    GoRoute(path: AppRoutes.favourites, builder: (context, state) => const FavPage()),
  ],
);
