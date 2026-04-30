import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../auth/presentation/auth_controller.dart';
import 'sidebar.dart';

class AppShell extends StatelessWidget {
  final Widget child;

  const AppShell({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);

    return Scaffold(
      drawer: isMobile ? const Drawer(child: Sidebar()) : null,

      appBar: isMobile
          ? AppBar(
        backgroundColor: AppColors.card,
        elevation: 1,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(LucideIcons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: const Text(
          'BizManager',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w900,
          ),
        ),
        actions: const [
          _LogoutButton(),
        ],
      )
          : null,

      body: Row(
        children: [
          if (!isMobile)
            const SizedBox(
              width: 270,
              child: Sidebar(),
            ),

          Expanded(
            child: Column(
              children: [
                if (!isMobile) const _TopBar(),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user!;

    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.card,
        boxShadow: [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(
            'Welcome back, ${user.username}',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: AppColors.textDark,
            ),
          ),

          const Spacer(),

          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.position,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                user.department,
                style: const TextStyle(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),

          const SizedBox(width: 12),

          CircleAvatar(
            backgroundColor: AppColors.yellow,
            child: Text(
              user.username.isNotEmpty
                  ? user.username.substring(0, 1).toUpperCase()
                  : 'U',
              style: const TextStyle(
                color: AppColors.textDark,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),

          const SizedBox(width: 12),

          const _LogoutButton(),
        ],
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  const _LogoutButton();

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Logout',
      icon: const Icon(
        LucideIcons.logOut,
        color: AppColors.textDark,
      ),
      onPressed: () {
        context.read<AuthController>().logout();

        // Reset navigation stack
        Navigator.of(context).popUntil((route) => route.isFirst);
      },
    );
  }
}