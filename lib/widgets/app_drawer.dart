import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../router.dart';
import '../services/auth_service.dart';

/// Navigation between Home and Favourites, plus Logout.
/// Uses context.go (Part C, Test 1): the target page replaces the stack.
class AppDrawer extends StatelessWidget {
  final String currentRoute;

  const AppDrawer({super.key, required this.currentRoute});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(AuthService.currentUser ?? ''),
            accountEmail: const Text('MyAnime'),
            currentAccountPicture: CircleAvatar(
              child: Text(
                (AuthService.currentUser ?? '?').characters.first.toUpperCase(),
                style: const TextStyle(fontSize: 24),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_outlined),
            title: const Text('Home'),
            selected: currentRoute == AppRoutes.home,
            onTap: () => _goTo(context, AppRoutes.home),
          ),
          ListTile(
            leading: const Icon(Icons.favorite_border),
            title: const Text('Favourites'),
            selected: currentRoute == AppRoutes.favourites,
            onTap: () => _goTo(context, AppRoutes.favourites),
          ),
          const Spacer(),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Log out'),
            onTap: () async {
              await AuthService.logOut();
              if (!context.mounted) return;
              context.go(AppRoutes.login);
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  void _goTo(BuildContext context, String route) {
    Navigator.of(context).pop(); // close the drawer
    if (route != currentRoute) context.go(route);
  }
}
