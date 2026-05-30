import 'package:biz_management/features/dashboard/presentation/widgets/sidebar_menu_item.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../../core/auth/role_access.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../butchery/products/presentation/products_page.dart';
import '../../../calendar/expense_events/presentation/expense_events_page.dart';
import '../../../calendar/income_events/presentation/income_events_page.dart';
import '../../../calendar/social_events/presentation/social_events_page.dart';
import '../../../financial/transfer_outs/presentation/transfer_outs_page.dart';
import '../../../indrive/cashups/presentation/cashups_page.dart';
import '../../../indrive/drivers/presentation/drivers_page.dart';
import '../../../indrive/vehicles/presentation/vehicles_page.dart';
import '../../../real_estate/assets/presentation/assets_page.dart';
import '../../../real_estate/rental_collection/presentation/rental_collection_page.dart';
import '../../../real_estate/tenants/presentation/tenants_page.dart';
import '../../../reports_page.dart';
import '../../../users_departments/departments/presentation/departments_page.dart';
import '../../../users_departments/users/presentation/users_page.dart';

class Sidebar extends StatefulWidget {
  const Sidebar({super.key});

  @override
  State<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  String? openedMenuKey;
  String selectedItemKey = 'dashboard';

  void _openMenu(String key) {
    setState(() {
      openedMenuKey = openedMenuKey == key ? null : key;
    });
  }

  void _selectChild({
    required String parentKey,
    required SidebarChildItem child,
  }) {
    setState(() {
      openedMenuKey = parentKey;
      selectedItemKey = child.keyName;
    });

    child.onTap?.call();
  }

  void _selectSingle(String key, VoidCallback? onTap) {
    setState(() {
      openedMenuKey = null;
      selectedItemKey = key;
    });

    onTap?.call();
  }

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
                Icon(LucideIcons.building2, color: AppColors.yellow, size: 34),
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

          const SizedBox(height: 24),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                children: [
                  SidebarMenuItem(
                    keyName: 'dashboard',
                    title: 'Dashboard',
                    icon: LucideIcons.layoutDashboard,
                    selected: selectedItemKey == 'dashboard',
                    onTap: () {
                      _selectSingle('dashboard', () {
                        Navigator.popUntil(context, (route) => route.isFirst);
                      });
                    },
                  ),

                  if (RoleAccess.canAccessUsers(user))
                    SidebarMenuItem(
                      keyName: 'users_departments',
                      title: 'Users & Departments',
                      icon: LucideIcons.users,
                      expanded: openedMenuKey == 'users_departments',
                      selectedChildKey: selectedItemKey,
                      onTap: () => _openMenu('users_departments'),
                      onChildTap: (child) => _selectChild(
                        parentKey: 'users_departments',
                        child: child,
                      ),
                      children: [
                        SidebarChildItem(
                          keyName: 'user_reports',
                          title: 'Reports',
                          icon: LucideIcons.barChart3,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ReportsPage(
                                  module: ReportModules.usersDepartments,
                                ),
                              ),
                            );
                          },
                        ),
                        SidebarChildItem(
                          keyName: 'users',
                          title: 'Users',
                          icon: LucideIcons.user,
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
                          keyName: 'departments',
                          title: 'Departments',
                          icon: LucideIcons.building2,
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
                      keyName: 'indrive',
                      title: 'InDrive',
                      icon: LucideIcons.car,
                      expanded: openedMenuKey == 'indrive',
                      selectedChildKey: selectedItemKey,
                      onTap: () => _openMenu('indrive'),
                      onChildTap: (child) =>
                          _selectChild(parentKey: 'indrive', child: child),
                      children: [
                        SidebarChildItem(
                          keyName: 'indrive_reports',
                          title: 'Reports',
                          icon: LucideIcons.barChart3,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ReportsPage(
                                  module: ReportModules.inDrive,
                                ),
                              ),
                            );
                          },
                        ),
                        SidebarChildItem(
                          keyName: 'vehicles',
                          title: 'Vehicles',
                          icon: LucideIcons.car,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const VehiclesPage(),
                              ),
                            );
                          },
                        ),
                        SidebarChildItem(
                          keyName: 'drivers',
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
                        SidebarChildItem(
                          keyName: 'cashups',
                          title: 'Cash Ups',
                          icon: LucideIcons.dollarSign,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const CashUpsPage(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),

                  if (RoleAccess.canAccessFinancial(user))
                    SidebarMenuItem(
                      keyName: 'financial',
                      title: 'Financial',
                      icon: LucideIcons.trendingUp,
                      expanded: openedMenuKey == 'financial',
                      selectedChildKey: selectedItemKey,
                      onTap: () => _openMenu('financial'),
                      onChildTap: (child) =>
                          _selectChild(parentKey: 'financial', child: child),
                      children: [
                        const SidebarChildItem(
                          keyName: 'income',
                          title: 'Income',
                          icon: LucideIcons.dollarSign,
                        ),
                        const SidebarChildItem(
                          keyName: 'expenses',
                          title: 'Expenses',
                          icon: LucideIcons.receipt,
                        ),
                        SidebarChildItem(
                          keyName: 'transfer_outs',
                          title: 'Transfer Outs',
                          icon: LucideIcons.send,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const TransferOutsPage(),
                              ),
                            );
                          },
                        ),
                        SidebarChildItem(
                          keyName: 'financial_reports',
                          title: 'Reports',
                          icon: LucideIcons.barChart3,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ReportsPage(
                                  module: ReportModules.financial,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),

                  if (RoleAccess.canAccessCalendar(user))
                    SidebarMenuItem(
                      keyName: 'calendar',
                      title: 'Calendar',
                      icon: LucideIcons.calendarDays,
                      expanded: openedMenuKey == 'calendar',
                      selectedChildKey: selectedItemKey,
                      onTap: () => _openMenu('calendar'),
                      onChildTap: (child) =>
                          _selectChild(parentKey: 'calendar', child: child),
                      children: [
                        SidebarChildItem(
                          keyName: 'social_events',
                          title: 'Social Events',
                          icon: LucideIcons.calendarDays,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SocialEventsPage(),
                              ),
                            );
                          },
                        ),
                        SidebarChildItem(
                          keyName: 'expense_events',
                          title: 'Expense Events',
                          icon: LucideIcons.dollarSign,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ExpenseEventsPage(),
                              ),
                            );
                          },
                        ),
                        SidebarChildItem(
                          keyName: 'income_events',
                          title: 'Income Events',
                          icon: LucideIcons.trendingUp,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const IncomeEventsPage(),
                              ),
                            );
                          },
                        ),
                        SidebarChildItem(
                          keyName: 'calendar_reports',
                          title: 'Reports',
                          icon: LucideIcons.barChart3,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ReportsPage(
                                  module: ReportModules.calendar,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),

                  if (RoleAccess.canAccessButchery(user))
                    SidebarMenuItem(
                      keyName: 'butchery',
                      title: 'Butchery',
                      icon: LucideIcons.shoppingCart,
                      expanded: openedMenuKey == 'butchery',
                      selectedChildKey: selectedItemKey,
                      onTap: () => _openMenu('butchery'),
                      onChildTap: (child) =>
                          _selectChild(parentKey: 'butchery', child: child),
                      children: [
                        SidebarChildItem(
                          keyName: 'butchery_reports',
                          title: 'Reports',
                          icon: LucideIcons.barChart3,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ReportsPage(
                                  module: ReportModules.butchery,
                                ),
                              ),
                            );
                          },
                        ),
                        SidebarChildItem(
                          keyName: 'products',
                          title: 'Products',
                          icon: LucideIcons.box,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ProductsPage(),
                              ),
                            );
                          },
                        ),
                        const SidebarChildItem(
                          keyName: 'sales',
                          title: 'Sales',
                          icon: LucideIcons.shoppingBag,
                        ),
                        const SidebarChildItem(
                          keyName: 'stock',
                          title: 'Stock',
                          icon: LucideIcons.box,
                        ),
                      ],
                    ),

                  if (RoleAccess.canAccessRealEstate(user))
                    SidebarMenuItem(
                      keyName: 'real_estate',
                      title: 'Real Estate',
                      icon: LucideIcons.home,
                      expanded: openedMenuKey == 'real_estate',
                      selectedChildKey: selectedItemKey,
                      onTap: () => _openMenu('real_estate'),
                      onChildTap: (child) =>
                          _selectChild(parentKey: 'real_estate', child: child),
                      children: [
                        SidebarChildItem(
                          keyName: 'real_estate_assets',
                          title: 'Assets',
                          icon: LucideIcons.building2,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AssetsPage(),
                              ),
                            );
                          },
                        ),
                        SidebarChildItem(
                          keyName: 'real_estate_tenants',
                          title: 'Tenants',
                          icon: LucideIcons.userCircle,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const TenantsPage(),
                              ),
                            );
                          },
                        ),
                        SidebarChildItem(
                          keyName: 'rental_collection',
                          title: 'Rental Collection',
                          icon: LucideIcons.dollarSign,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const RentalCollectionPage(),
                              ),
                            );
                          },
                        ),
                        SidebarChildItem(
                          keyName: 'real_estate_reports',
                          title: 'Reports',
                          icon: LucideIcons.barChart3,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ReportsPage(
                                  module: ReportModules.realEstate,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),

          Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0x22FFFFFF))),
            ),
            child: ListTile(
              leading: const Icon(LucideIcons.logOut, color: Colors.white70),
              title: const Text(
                'Logout',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onTap: () => context.read<AuthController>().logout(),
            ),
          ),

          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
