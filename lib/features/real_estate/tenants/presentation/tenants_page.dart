import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../dashboard/presentation/widgets/app_shell.dart';
import '../../assets/data/asset_local_data_source.dart';
import '../../assets/data/asset_model.dart';
import '../../assets/data/asset_remote_data_source.dart';
import '../../assets/data/asset_repository.dart';
import '../data/tenant_history_model.dart';
import '../data/tenant_local_data_source.dart';
import '../data/tenant_model.dart';
import '../data/tenant_remote_data_source.dart';
import '../data/tenant_repository.dart';
import 'tenant_controller.dart';

class TenantsPage extends StatelessWidget {
  const TenantsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthController>().authService;

    return ChangeNotifierProvider(
      create: (_) => TenantController(
        repository: TenantRepository(
          remote: TenantRemoteDataSource(
            apiClient: ApiClient(authService: authService),
          ),
          local: TenantLocalDataSource(),
        ),
      )..load(),
      child: const _TenantsView(),
    );
  }
}

class _TenantsView extends StatefulWidget {
  const _TenantsView();

  @override
  State<_TenantsView> createState() => _TenantsViewState();
}

class _TenantsViewState extends State<_TenantsView> {
  String search = '';

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TenantController>();

    final filtered = controller.tenants.where((tenant) {
      final query = search.toLowerCase();

      return tenant.fullName.toLowerCase().contains(query) ||
          tenant.phone.toLowerCase().contains(query) ||
          tenant.email.toLowerCase().contains(query) ||
          tenant.idNumber.toLowerCase().contains(query) ||
          tenant.status.toLowerCase().contains(query);
    }).toList();

    return AppShell(
      child: SafeArea(
        child: Stack(
          children: [
            RefreshIndicator(
              onRefresh: controller.load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                child: Column(
                  children: [
                    _HeroHeader(
                      refreshing: controller.refreshing,
                      onAdd: () => _showTenantForm(context),
                      onPdf: () => _run(context, controller.downloadTenantsPdf),
                      onExcel: () =>
                          _run(context, controller.downloadTenantsExcel),
                    ),
                    const SizedBox(height: 22),
                    _StatsGrid(
                      activeTenants: controller.activeTenants,
                      totalMonthlyRent: controller.totalMonthlyRent,
                      occupiedProperties: controller.occupiedProperties,
                    ),
                    const SizedBox(height: 22),
                    if (controller.showingCachedData) const _OfflineBanner(),
                    if (controller.error != null) ...[
                      _ErrorBanner(message: controller.error!),
                      const SizedBox(height: 14),
                    ],
                    _TenantsCard(
                      tenants: filtered,
                      loading: controller.loading && controller.tenants.isEmpty,
                      searchChanged: (value) => setState(() => search = value),
                      onAdd: () => _showTenantForm(context),
                      onEdit: (tenant) => _showTenantForm(context, tenant),
                      onMove: (tenant) => _showMoveTenantSheet(context, tenant),
                      onHistory: (tenant) => _showHistorySheet(context, tenant),
                      onRemove: (tenant) => _confirmRemove(context, tenant),
                    ),
                  ],
                ),
              ),
            ),
            if (controller.saving || controller.actionLoading)
              Container(
                color: Colors.black.withOpacity(.08),
                child: const Center(child: _ActionLoader()),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Action completed successfully.')),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _showTenantForm(
    BuildContext context, [
    TenantModel? tenant,
  ]) async {
    final controller = context.read<TenantController>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return ChangeNotifierProvider.value(
          value: controller,
          child: _TenantFormSheet(tenant: tenant),
        );
      },
    );

    if (saved == true && context.mounted) {
      await controller.load();
    }
  }

  Future<void> _showMoveTenantSheet(
    BuildContext context,
    TenantModel tenant,
  ) async {
    final controller = context.read<TenantController>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return ChangeNotifierProvider.value(
          value: controller,
          child: _MoveTenantSheet(tenant: tenant),
        );
      },
    );

    if (saved == true && context.mounted) {
      await controller.load();
    }
  }

  Future<void> _showHistorySheet(
    BuildContext context,
    TenantModel tenant,
  ) async {
    final controller = context.read<TenantController>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return ChangeNotifierProvider.value(
          value: controller,
          child: _TenantHistorySheet(tenant: tenant),
        );
      },
    );
  }

  Future<void> _confirmRemove(BuildContext context, TenantModel tenant) async {
    final controller = context.read<TenantController>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove tenant?'),
        content: Text('Are you sure you want to remove ${tenant.fullName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(LucideIcons.trash2, size: 18),
            label: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await _run(context, () => controller.removeTenant(tenant.id));
  }
}

class _HeroHeader extends StatelessWidget {
  final bool refreshing;
  final VoidCallback onAdd;
  final VoidCallback onPdf;
  final VoidCallback onExcel;

  const _HeroHeader({
    required this.refreshing,
    required this.onAdd,
    required this.onPdf,
    required this.onExcel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: AppColors.darkNavy,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 760;

          final title = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                refreshing ? 'Tenants • Syncing...' : 'Tenants',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Manage your property tenants and rental history',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          );

          final actions = Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: onPdf,
                icon: const Icon(LucideIcons.fileDown, size: 18),
                label: const Text('PDF Report'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onExcel,
                icon: const Icon(LucideIcons.fileSpreadsheet, size: 18),
                label: const Text('Excel Report'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: onAdd,
                icon: const Icon(LucideIcons.plus),
                label: const Text('Add Tenant'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.yellow,
                  foregroundColor: AppColors.textDark,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, const SizedBox(height: 22), actions],
            );
          }

          return Row(
            children: [
              Expanded(child: title),
              actions,
            ],
          );
        },
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final int activeTenants;
  final double totalMonthlyRent;
  final int occupiedProperties;

  const _StatsGrid({
    required this.activeTenants,
    required this.totalMonthlyRent,
    required this.occupiedProperties,
  });

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 760;
    final money = NumberFormat.currency(symbol: '\$');

    return GridView.count(
      crossAxisCount: mobile ? 1 : 3,
      childAspectRatio: mobile ? 2.4 : 2.8,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      children: [
        _StatCard(
          title: 'Active Tenants',
          value: activeTenants.toString(),
          subtitle: 'Current tenants',
          icon: LucideIcons.userCircle,
        ),
        _StatCard(
          title: 'Total Monthly Rent',
          value: money.format(totalMonthlyRent),
          subtitle: 'Expected monthly income',
          icon: LucideIcons.badgeDollarSign,
          yellowIcon: true,
        ),
        _StatCard(
          title: 'Occupied Properties',
          value: occupiedProperties.toString(),
          subtitle: 'Properties with tenants',
          icon: LucideIcons.userCircle,
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final bool yellowIcon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    this.yellowIcon = false,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = yellowIcon ? AppColors.yellow : AppColors.navy;
    final bgColor = yellowIcon ? AppColors.softYellow : const Color(0xFFEFF3F7);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor),
          ),
        ],
      ),
    );
  }
}

class _TenantsCard extends StatelessWidget {
  final List<TenantModel> tenants;
  final bool loading;
  final ValueChanged<String> searchChanged;
  final VoidCallback onAdd;
  final ValueChanged<TenantModel> onEdit;
  final ValueChanged<TenantModel> onMove;
  final ValueChanged<TenantModel> onHistory;
  final ValueChanged<TenantModel> onRemove;

  const _TenantsCard({
    required this.tenants,
    required this.loading,
    required this.searchChanged,
    required this.onAdd,
    required this.onEdit,
    required this.onMove,
    required this.onHistory,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 760;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(22),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'All Tenants',
                        style: TextStyle(
                          color: AppColors.textDark,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Manage tenant information and movements',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(LucideIcons.plus),
                  label: const Text('Add Tenant'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.yellow,
                    foregroundColor: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: SizedBox(
              width: isMobile ? double.infinity : 300,
              child: TextField(
                onChanged: searchChanged,
                decoration: InputDecoration(
                  hintText: 'Search tenants',
                  isDense: true,
                  prefixIcon: const Icon(LucideIcons.search, size: 18),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Divider(height: 1),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            )
          else if (tenants.isEmpty)
            const Padding(
              padding: EdgeInsets.all(34),
              child: Text(
                'No tenants found. Add your first tenant to get started.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else if (isMobile)
            Column(
              children: tenants
                  .map(
                    (tenant) => _MobileTenantTile(
                      tenant: tenant,
                      onEdit: () => onEdit(tenant),
                      onMove: () => onMove(tenant),
                      onHistory: () => onHistory(tenant),
                      onRemove: () => onRemove(tenant),
                    ),
                  )
                  .toList(),
            )
          else
            _TenantsTable(
              tenants: tenants,
              onEdit: onEdit,
              onMove: onMove,
              onHistory: onHistory,
              onRemove: onRemove,
            ),
        ],
      ),
    );
  }
}

class _TenantsTable extends StatelessWidget {
  final List<TenantModel> tenants;
  final ValueChanged<TenantModel> onEdit;
  final ValueChanged<TenantModel> onMove;
  final ValueChanged<TenantModel> onHistory;
  final ValueChanged<TenantModel> onRemove;

  const _TenantsTable({
    required this.tenants,
    required this.onEdit,
    required this.onMove,
    required this.onHistory,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(symbol: '\$');

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 44,
        headingTextStyle: const TextStyle(
          color: AppColors.textDark,
          fontWeight: FontWeight.w900,
        ),
        columns: const [
          DataColumn(label: Text('Tenant Name')),
          DataColumn(label: Text('Contact')),
          DataColumn(label: Text('Property')),
          DataColumn(label: Text('Monthly Rent')),
          DataColumn(label: Text('Status')),
          DataColumn(label: Text('Actions')),
        ],
        rows: tenants.map((tenant) {
          return DataRow(
            cells: [
              DataCell(
                Row(
                  children: [
                    const Icon(
                      LucideIcons.userCircle,
                      size: 18,
                      color: AppColors.navy,
                    ),
                    const SizedBox(width: 8),
                    Text(tenant.fullName),
                  ],
                ),
              ),
              DataCell(
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_displayDash(tenant.phone)),
                    Text(
                      _displayDash(tenant.email),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              DataCell(Text('Asset #${tenant.currentHouseId}')),
              DataCell(
                Text(
                  '${money.format(tenant.monthlyRent)}/mo',
                  style: const TextStyle(
                    color: AppColors.green,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              DataCell(_StatusChip(status: tenant.status)),
              DataCell(
                Wrap(
                  spacing: 4,
                  children: [
                    IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(LucideIcons.pencil, size: 18),
                      onPressed: () => onEdit(tenant),
                    ),
                    IconButton(
                      tooltip: 'Move Tenant',
                      icon: const Icon(LucideIcons.arrowRightLeft, size: 18),
                      onPressed: () => onMove(tenant),
                    ),
                    IconButton(
                      tooltip: 'History',
                      icon: const Icon(LucideIcons.history, size: 18),
                      onPressed: () => onHistory(tenant),
                    ),
                    IconButton(
                      tooltip: 'Remove',
                      icon: const Icon(
                        LucideIcons.trash2,
                        color: AppColors.red,
                        size: 18,
                      ),
                      onPressed: () => onRemove(tenant),
                    ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _MobileTenantTile extends StatelessWidget {
  final TenantModel tenant;
  final VoidCallback onEdit;
  final VoidCallback onMove;
  final VoidCallback onHistory;
  final VoidCallback onRemove;

  const _MobileTenantTile({
    required this.tenant,
    required this.onEdit,
    required this.onMove,
    required this.onHistory,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(symbol: '\$');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(LucideIcons.userCircle, color: AppColors.navy),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tenant.fullName,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              _StatusChip(status: tenant.status),
            ],
          ),
          const SizedBox(height: 10),
          _InfoLine('Phone', _displayDash(tenant.phone)),
          _InfoLine('Email', _displayDash(tenant.email)),
          _InfoLine('ID Number', _displayDash(tenant.idNumber)),
          _InfoLine('Property', 'Asset #${tenant.currentHouseId}'),
          _InfoLine(
            'Monthly Rent',
            '${money.format(tenant.monthlyRent)}/mo',
            valueColor: AppColors.green,
          ),
          _InfoLine('Move In', _formatDate(tenant.moveInDate)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onEdit,
                icon: const Icon(LucideIcons.pencil, size: 16),
                label: const Text('Edit'),
              ),
              OutlinedButton.icon(
                onPressed: onMove,
                icon: const Icon(LucideIcons.arrowRightLeft, size: 16),
                label: const Text('Move'),
              ),
              OutlinedButton.icon(
                onPressed: onHistory,
                icon: const Icon(LucideIcons.history, size: 16),
                label: const Text('History'),
              ),
              IconButton(
                onPressed: onRemove,
                icon: const Icon(LucideIcons.trash2, color: AppColors.red),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TenantFormSheet extends StatefulWidget {
  final TenantModel? tenant;

  const _TenantFormSheet({this.tenant});

  @override
  State<_TenantFormSheet> createState() => _TenantFormSheetState();
}

class _TenantFormSheetState extends State<_TenantFormSheet> {
  final formKey = GlobalKey<FormState>();

  List<AssetModel> assets = [];

  int? currentHouseId;
  DateTime moveInDate = DateTime.now();

  late final TextEditingController firstNameController;
  late final TextEditingController lastNameController;
  late final TextEditingController phoneController;
  late final TextEditingController emailController;
  late final TextEditingController idNumberController;
  late final TextEditingController monthlyRentController;
  late final TextEditingController rentDueDayController;
  late final TextEditingController statusController;

  bool loadingAssets = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();

    final tenant = widget.tenant;

    firstNameController = TextEditingController(text: tenant?.firstName ?? '');
    lastNameController = TextEditingController(text: tenant?.lastName ?? '');
    phoneController = TextEditingController(text: tenant?.phone ?? '');
    emailController = TextEditingController(text: tenant?.email ?? '');
    idNumberController = TextEditingController(text: tenant?.idNumber ?? '');
    monthlyRentController = TextEditingController(
      text: tenant?.monthlyRent.toString() ?? '',
    );
    rentDueDayController = TextEditingController(
      text: tenant?.rentDueDay.toString() ?? '1',
    );
    statusController = TextEditingController(text: tenant?.status ?? 'Active');

    currentHouseId = tenant?.currentHouseId;
    moveInDate = tenant?.moveInDate ?? DateTime.now();

    _loadAssets();
  }

  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    idNumberController.dispose();
    monthlyRentController.dispose();
    rentDueDayController.dispose();
    statusController.dispose();
    super.dispose();
  }

  Future<void> _loadAssets() async {
    final authService = context.read<AuthController>().authService;

    final repo = AssetRepository(
      remote: AssetRemoteDataSource(
        apiClient: ApiClient(authService: authService),
      ),
      local: AssetLocalDataSource(),
    );

    final loadedAssets = await repo.refreshAssets();

    if (!mounted) return;

    setState(() {
      assets = loadedAssets;
      loadingAssets = false;
    });
  }

  double _toDouble(TextEditingController controller) {
    return double.tryParse(controller.text.trim()) ?? 0;
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => saving = true);

    final tenant = TenantModel(
      id: widget.tenant?.id ?? 0,
      firstName: firstNameController.text.trim(),
      lastName: lastNameController.text.trim(),
      phone: phoneController.text.trim(),
      email: emailController.text.trim(),
      idNumber: idNumberController.text.trim(),
      currentHouseId: currentHouseId ?? 0,
      moveInDate: moveInDate,
      monthlyRent: _toDouble(monthlyRentController),
      rentDueDay: int.tryParse(rentDueDayController.text.trim()) ?? 1,
      status: statusController.text.trim().isEmpty
          ? 'Active'
          : statusController.text.trim(),
      createdAt: widget.tenant?.createdAt,
      updatedAt: widget.tenant?.updatedAt,
    );

    try {
      final controller = context.read<TenantController>();

      if (widget.tenant == null) {
        await controller.captureTenant(tenant);
      } else {
        await controller.updateTenant(tenant);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.tenant != null;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .92,
        ),
        padding: const EdgeInsets.all(22),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: loadingAssets
            ? const Center(child: CircularProgressIndicator())
            : Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text(
                            editing ? 'Edit Tenant' : 'Add Tenant',
                            style: const TextStyle(
                              color: AppColors.textDark,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(LucideIcons.x),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _FormField(
                        controller: firstNameController,
                        label: 'First Name',
                        requiredField: true,
                      ),
                      _FormField(
                        controller: lastNameController,
                        label: 'Last Name',
                        requiredField: true,
                      ),
                      _FormField(
                        controller: phoneController,
                        label: 'Phone',
                        requiredField: true,
                        keyboardType: TextInputType.phone,
                      ),
                      _FormField(
                        controller: emailController,
                        label: 'Email',
                        keyboardType: TextInputType.emailAddress,
                      ),
                      _FormField(
                        controller: idNumberController,
                        label: 'ID Number',
                        requiredField: true,
                      ),
                      DropdownButtonFormField<int>(
                        value: currentHouseId,
                        decoration: _inputDecoration('Current Asset / House'),
                        items: assets.map((asset) {
                          return DropdownMenuItem(
                            value: asset.id,
                            child: Text(
                              '${asset.assetName} • ${asset.address}',
                            ),
                          );
                        }).toList(),
                        validator: (value) =>
                            value == null ? 'Current asset is required' : null,
                        onChanged: (value) {
                          setState(() => currentHouseId = value);
                        },
                      ),
                      const SizedBox(height: 14),
                      _DatePickerTile(
                        label: 'Move In Date',
                        date: moveInDate,
                        onPick: (date) => setState(() => moveInDate = date),
                      ),
                      const SizedBox(height: 14),
                      _FormField(
                        controller: monthlyRentController,
                        label: 'Monthly Rent',
                        requiredField: true,
                        number: true,
                      ),
                      _FormField(
                        controller: rentDueDayController,
                        label: 'Rent Due Day',
                        requiredField: true,
                        number: true,
                      ),
                      if (editing)
                        _FormField(
                          controller: statusController,
                          label: 'Status',
                          requiredField: true,
                        ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton.icon(
                          onPressed: saving ? null : _save,
                          icon: saving
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(LucideIcons.save),
                          label: Text(saving ? 'Saving...' : 'Save Tenant'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.darkNavy,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _MoveTenantSheet extends StatefulWidget {
  final TenantModel tenant;

  const _MoveTenantSheet({required this.tenant});

  @override
  State<_MoveTenantSheet> createState() => _MoveTenantSheetState();
}

class _MoveTenantSheetState extends State<_MoveTenantSheet> {
  final formKey = GlobalKey<FormState>();

  List<AssetModel> assets = [];

  int? newAssetId;
  DateTime moveInDate = DateTime.now();

  late final TextEditingController newMonthlyRentController;
  late final TextEditingController reasonController;

  bool loadingAssets = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();

    newAssetId = widget.tenant.currentHouseId;
    newMonthlyRentController = TextEditingController(
      text: widget.tenant.monthlyRent.toString(),
    );
    reasonController = TextEditingController();
    _loadAssets();
  }

  @override
  void dispose() {
    newMonthlyRentController.dispose();
    reasonController.dispose();
    super.dispose();
  }

  Future<void> _loadAssets() async {
    final authService = context.read<AuthController>().authService;

    final repo = AssetRepository(
      remote: AssetRemoteDataSource(
        apiClient: ApiClient(authService: authService),
      ),
      local: AssetLocalDataSource(),
    );

    final loadedAssets = await repo.refreshAssets();

    if (!mounted) return;

    setState(() {
      assets = loadedAssets;
      loadingAssets = false;
    });
  }

  double _toDouble(TextEditingController controller) {
    return double.tryParse(controller.text.trim()) ?? 0;
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => saving = true);

    try {
      await context.read<TenantController>().moveTenant(
        tenantId: widget.tenant.id,
        newAssetId: newAssetId ?? 0,
        newMonthlyRent: _toDouble(newMonthlyRentController),
        moveInDate: moveInDate,
        reason: reasonController.text.trim(),
      );

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .92,
        ),
        padding: const EdgeInsets.all(22),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: loadingAssets
            ? const Center(child: CircularProgressIndicator())
            : Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Move ${widget.tenant.fullName}',
                              style: const TextStyle(
                                color: AppColors.textDark,
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(LucideIcons.x),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      DropdownButtonFormField<int>(
                        value: newAssetId,
                        decoration: _inputDecoration('New Asset / House'),
                        items: assets.map((asset) {
                          return DropdownMenuItem(
                            value: asset.id,
                            child: Text(
                              '${asset.assetName} • ${asset.address}',
                            ),
                          );
                        }).toList(),
                        validator: (value) =>
                            value == null ? 'New asset is required' : null,
                        onChanged: (value) =>
                            setState(() => newAssetId = value),
                      ),
                      const SizedBox(height: 14),
                      _FormField(
                        controller: newMonthlyRentController,
                        label: 'New Monthly Rent',
                        number: true,
                        requiredField: true,
                      ),
                      _DatePickerTile(
                        label: 'Move In Date',
                        date: moveInDate,
                        onPick: (date) => setState(() => moveInDate = date),
                      ),
                      const SizedBox(height: 14),
                      _FormField(
                        controller: reasonController,
                        label: 'Reason',
                        requiredField: true,
                        maxLines: 3,
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton.icon(
                          onPressed: saving ? null : _save,
                          icon: saving
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(LucideIcons.arrowRightLeft),
                          label: Text(saving ? 'Moving...' : 'Move Tenant'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.darkNavy,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _TenantHistorySheet extends StatefulWidget {
  final TenantModel tenant;

  const _TenantHistorySheet({required this.tenant});

  @override
  State<_TenantHistorySheet> createState() => _TenantHistorySheetState();
}

class _TenantHistorySheetState extends State<_TenantHistorySheet> {
  List<TenantHistoryModel> history = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final result = await context.read<TenantController>().loadTenantHistory(
        widget.tenant.id,
      );

      if (!mounted) return;

      setState(() {
        history = result;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(symbol: '\$');

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .85,
      ),
      padding: const EdgeInsets.all(22),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${widget.tenant.fullName} History',
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(LucideIcons.x),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (loading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (error != null)
            Expanded(
              child: Center(
                child: Text(
                  error!,
                  style: const TextStyle(color: AppColors.red),
                ),
              ),
            )
          else if (history.isEmpty)
            const Expanded(
              child: Center(
                child: Text(
                  'No tenant movement history found.',
                  style: TextStyle(color: AppColors.textMuted),
                ),
              ),
            )
          else
            Expanded(
              child: ListView.separated(
                itemCount: history.length,
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (context, index) {
                  final item = history[index];

                  return ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.softYellow,
                      child: Icon(LucideIcons.history, color: AppColors.navy),
                    ),
                    title: Text(
                      item.assetName,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Move in: ${_formatDate(item.moveInDate)}'),
                        Text('Move out: ${_formatDate(item.moveOutDate)}'),
                        Text('Reason: ${_displayDash(item.reason)}'),
                      ],
                    ),
                    trailing: Text(
                      '${money.format(item.monthlyRent)}/mo',
                      style: const TextStyle(
                        color: AppColors.green,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final lower = status.toLowerCase();

    Color color = AppColors.navy;

    if (lower == 'active') color = AppColors.green;
    if (lower == 'inactive' || lower == 'removed') color = AppColors.red;

    return Chip(
      label: Text(status),
      visualDensity: VisualDensity.compact,
      labelStyle: TextStyle(color: color, fontWeight: FontWeight.w900),
    );
  }
}

class _FormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool number;
  final bool requiredField;
  final int maxLines;
  final TextInputType? keyboardType;

  const _FormField({
    required this.controller,
    required this.label,
    this.number = false,
    this.requiredField = false,
    this.maxLines = 1,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: number
            ? const TextInputType.numberWithOptions(decimal: true)
            : keyboardType,
        validator: requiredField
            ? (value) {
                if (value == null || value.trim().isEmpty) {
                  return '$label is required';
                }
                return null;
              }
            : null,
        decoration: _inputDecoration(label),
      ),
    );
  }
}

class _DatePickerTile extends StatelessWidget {
  final String label;
  final DateTime date;
  final ValueChanged<DateTime> onPick;

  const _DatePickerTile({
    required this.label,
    required this.date,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );

        if (picked != null) onPick(picked);
      },
      child: InputDecorator(
        decoration: _inputDecoration(
          label,
        ).copyWith(suffixIcon: const Icon(LucideIcons.calendarDays)),
        child: Text(_formatDate(date)),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoLine(this.label, this.value, {this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 7),
      child: Row(
        children: [
          Text(label, style: const TextStyle(color: AppColors.textMuted)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: valueColor ?? AppColors.textDark,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.softYellow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: const Row(
        children: [
          Icon(LucideIcons.wifiOff, color: AppColors.navy),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'You are viewing saved tenants. Online refresh is unavailable.',
              style: TextStyle(
                color: AppColors.textDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE7E7),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.alertTriangle, color: AppColors.red),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.red,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionLoader extends StatelessWidget {
  const _ActionLoader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
          SizedBox(width: 14),
          Text(
            'Please wait...',
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

InputDecoration _inputDecoration(String label) {
  return InputDecoration(
    labelText: label,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
  );
}

String _formatDate(DateTime? date) {
  if (date == null) return '-';
  return DateFormat('dd/MM/yyyy').format(date);
}

String _displayDash(String value) {
  return value.trim().isEmpty ? '-' : value;
}
