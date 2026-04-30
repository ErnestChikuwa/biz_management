import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../../core/auth/role_access.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../widgets/app_shell.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/module_card.dart';
import '../widgets/stat_card.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final user = auth.user!;

    final statCards = <Widget>[
      if (RoleAccess.canAccessInDrive(user))
        const StatCard(
          title: 'Total Vehicles',
          value: '2',
          subtitle: 'Active fleet assets',
          icon: LucideIcons.truck,
        ),
      if (RoleAccess.canAccessInDrive(user))
        const StatCard(
          title: 'Active Drivers',
          value: '1',
          subtitle: 'Currently employed',
          icon: LucideIcons.users,
          yellowIcon: true,
        ),
      if (RoleAccess.canAccessFinancial(user))
        const StatCard(
          title: 'Total Income',
          value: '\$685.00',
          subtitle: 'All sources',
          icon: LucideIcons.trendingUp,
        ),
      if (RoleAccess.canAccessFinancial(user))
        const StatCard(
          title: 'Total Expenses',
          value: '\$2534.00',
          subtitle: 'All categories',
          icon: LucideIcons.package,
          yellowIcon: true,
        ),
    ];

    final moduleCards = <Widget>[
      if (RoleAccess.canAccessInDrive(user))
        const ModuleCard(
          icon: LucideIcons.truck,
          title: 'Fleet Management',
          description: 'Manage vehicles, drivers, and daily operations',
          items: {
            'Vehicles': '2',
            'Drivers': '1',
          },
        ),
      if (RoleAccess.canAccessButchery(user))
        const ModuleCard(
          icon: LucideIcons.shoppingCart,
          title: 'Butchery Operations',
          description: 'Track inventory, sales, and stock valuation',
          items: {
            'Products': '2',
            "Today's Sales": '\$0.00',
          },
          highlightGreen: true,
        ),
      if (RoleAccess.canAccessFinancial(user))
        const ModuleCard(
          icon: LucideIcons.dollarSign,
          title: 'Financial Tracking',
          description: 'Monitor income and expenses across departments',
          items: {
            'Total Income': '\$685.00',
            'Total Expenses': '\$2534.00',
          },
          financial: true,
        ),
      if (RoleAccess.canAccessRealEstate(user))
        const ModuleCard(
          icon: LucideIcons.home,
          title: 'Real Estate',
          description: 'Manage properties, tenants, and rental payments',
          items: {
            'Properties': '0',
            'Tenants': '0',
          },
        ),
    ];

    return AppShell(
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
             /* _MobileHeader(
                username: user.username,
                position: user.position,
              ),

              const SizedBox(height: 18),*/

              DashboardHeader(
                username: user.username,
              ),

              const SizedBox(height: 24),

              if (statCards.isNotEmpty)
                _ResponsiveStatsGrid(cards: statCards)
              else
                const _NoAccessCard(),

              const SizedBox(height: 26),

              Text(
                'Modules',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w900,
                ),
              ),

              const SizedBox(height: 14),

              if (moduleCards.isNotEmpty)
                _ResponsiveModuleList(cards: moduleCards)
              else
                const _NoAccessCard(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResponsiveStatsGrid extends StatelessWidget {
  final List<Widget> cards;

  const _ResponsiveStatsGrid({
    required this.cards,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        int crossAxisCount;
        double childAspectRatio;

        if (width < 600) {
          crossAxisCount = 1;
          childAspectRatio = 2.05;
        } else if (width < 1000) {
          crossAxisCount = 2;
          childAspectRatio = 2.15;
        } else {
          crossAxisCount = 4;
          childAspectRatio = 1.8;
        }

        return GridView.builder(
          itemCount: cards.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: childAspectRatio,
          ),
          itemBuilder: (context, index) => cards[index],
        );
      },
    );
  }
}

class _ResponsiveModuleList extends StatelessWidget {
  final List<Widget> cards;

  const _ResponsiveModuleList({
    required this.cards,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        if (width < 700) {
          return Column(
            children: cards
                .map(
                  (card) => Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: card,
              ),
            )
                .toList(),
          );
        }

        final crossAxisCount = width < 1100 ? 2 : 3;

        return GridView.builder(
          itemCount: cards.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 18,
            crossAxisSpacing: 18,
            childAspectRatio: width < 1100 ? 1.05 : 1.08,
          ),
          itemBuilder: (context, index) => cards[index],
        );
      },
    );
  }
}

/*
class _MobileHeader extends StatelessWidget {
  final String username;
  final String position;

  const _MobileHeader({
    required this.username,
    required this.position,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Builder(
          builder: (context) {
            return IconButton(
              icon: const Icon(
                LucideIcons.menu,
                color: AppColors.textDark,
              ),
              onPressed: () {
                Scaffold.maybeOf(context)?.openDrawer();
              },
            );
          },
        ),
        const SizedBox(width: 8),
        const Expanded(
          child: Text(
            'BizManager',
            style: TextStyle(
              color: AppColors.textDark,
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Logout',
          icon: const Icon(
            LucideIcons.logOut,
            color: AppColors.textDark,
          ),
          onPressed: () {
            context.read<AuthController>().logout();
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
        ),
      ],
    );
  }
}
*/

class _NoAccessCard extends StatelessWidget {
  const _NoAccessCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: const Row(
        children: [
          Icon(
            LucideIcons.shieldAlert,
            color: AppColors.navy,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'No dashboard modules are available for your current role.',
              style: TextStyle(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}