import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/auth/role_access.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../indrive/drivers/presentation/drivers_page.dart';
import '../../../indrive/vehicles/presentation/vehicles_page.dart';
import '../../../users_departments/departments/presentation/departments_page.dart';
import '../../../users_departments/users/presentation/users_page.dart';
import 'sidebar_menu_item.dart';

class Sidebar extends StatelessWidget {
  const Sidebar({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final user = auth.user!;

    return Container(
      color: AppColors.darkNavy,
      child: Column(
        children: [
          const SizedBox(height: 24),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 22),
            child: Row(
              children: [
                Icon(
                  LucideIcons.building2,
                  color: AppColors.yellow,
                  size: 34,
                ),
                SizedBox(width: 12),
                Text(
                  'BizManager',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          const SidebarMenuItem(
            title: 'Dashboard',
            icon: LucideIcons.layoutDashboard,
            selected: true,
          ),

          if (RoleAccess.canAccessUsers(user))
            SidebarMenuItem(
              title: 'Users & Departments',
              icon: LucideIcons.users,
              children: [
                SidebarChildItem(
                  title: 'Reports',
                  icon: LucideIcons.barChart3,
                  onTap: () {},
                ),
                SidebarChildItem(
                  title: 'Users',
                  icon: LucideIcons.user,
                  // selected: true,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const UsersPage(),
                      ),
                    );
                  },
                ),
                SidebarChildItem(
                  title: 'Departments',
                  icon: LucideIcons.building2,
                  // selected: true,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const DepartmentsPage(),
                      ),
                    );
                  },
                ),
              ],
            ),

          if (RoleAccess.canAccessInDrive(user))
            SidebarMenuItem(
              title: 'InDrive',
              icon: LucideIcons.car,
              children: [
                SidebarChildItem(title: 'Vehicles', onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const VehiclesPage(),
                    ),
                  );
                },),
                SidebarChildItem(
                  title: 'Drivers',
                  icon: LucideIcons.users,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const DriversPage(),
                      ),
                    );
                  },
                ),
                const SidebarChildItem(title: 'Trips')]
                // 'Vehicles', 'Drivers', 'Trips'],
            ),



          if (RoleAccess.canAccessFinancial(user))
            const SidebarMenuItem(
              title: 'Financial',
              icon: LucideIcons.trendingUp,
              children: [
                SidebarChildItem(title: 'Income'),
                SidebarChildItem(title: 'Expenses'),
                SidebarChildItem(title: 'Reports')
              ]
            ),

          if (RoleAccess.canAccessCalendar(user))
            const SidebarMenuItem(
              title: 'Calendar',
              icon: LucideIcons.calendarDays,
                children: [
                  SidebarChildItem(title: 'Events'),
                  SidebarChildItem(title: 'Reminders'),
                ]
            ),

          if (RoleAccess.canAccessButchery(user))
            const SidebarMenuItem(
              title: 'Butchery',
              icon: LucideIcons.shoppingCart,
              children: [
                SidebarChildItem(title: 'Products'),
                SidebarChildItem(title: 'Sales'),
                SidebarChildItem(title: 'Stock')
              ]
            ),

          if (RoleAccess.canAccessRealEstate(user))
            const SidebarMenuItem(
              title: 'Real Estate',
              icon: LucideIcons.home,
              children: [
                SidebarChildItem(title: 'Properties'),
                SidebarChildItem(title: 'Tenants'),
                SidebarChildItem(title: 'Payments')
              ]
            ),

          const Spacer(),

          ListTile(
            leading: const Icon(
              LucideIcons.logOut,
              color: Colors.white70,
            ),
            title: const Text(
              'Logout',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            onTap: () => context.read<AuthController>().logout(),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }
}