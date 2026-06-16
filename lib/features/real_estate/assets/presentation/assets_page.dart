import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../dashboard/presentation/widgets/app_shell.dart';
import '../../tenants/data/tenant_local_data_source.dart';
import '../../tenants/data/tenant_remote_data_source.dart';
import '../../tenants/data/tenant_repository.dart';
import '../../tenants/presentation/tenant_controller.dart';
import '../data/asset_local_data_source.dart';
import '../data/asset_model.dart';
import '../data/asset_remote_data_source.dart';
import '../data/asset_repository.dart';
import '../data/capital_expenditure_model.dart';
import 'asset_controller.dart';

class AssetsPage extends StatelessWidget {
  const AssetsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthController>().authService;

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AssetController(
            repository: AssetRepository(
              remote: AssetRemoteDataSource(
                apiClient: ApiClient(authService: authService),
              ),
              local: AssetLocalDataSource(),
            ),
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => TenantController(
            repository: TenantRepository(
              remote: TenantRemoteDataSource(
                apiClient: ApiClient(authService: authService),
              ),
              local: TenantLocalDataSource(),
            ),
          )..load(),
        ),
      ],
      child: const _AssetsView(),
    );
  }
}

class _AssetsView extends StatefulWidget {
  const _AssetsView();

  @override
  State<_AssetsView> createState() => _AssetsViewState();
}

class _AssetsViewState extends State<_AssetsView> {
  String search = '';

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AssetController>();

    final filteredAssets = controller.assets.where((asset) {
      final query = search.toLowerCase();

      return asset.assetName.toLowerCase().contains(query) ||
          asset.currentTenantName.toLowerCase().contains(query) ||
          asset.address.toLowerCase().contains(query);
    }).toList();

    final filteredCapex = controller.capitalExpenditures.where((item) {
      final query = search.toLowerCase();

      return item.category.toLowerCase().contains(query) ||
          item.reason.toLowerCase().contains(query) ||
          item.narration.toLowerCase().contains(query);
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
                      selectedTab: controller.selectedTab,
                      onAddAsset: () => _showAssetForm(context),
                      onAddCapex: () => _showCapexForm(context),
                      onDownloadAssetsPdf: () => _run(
                        context,
                        controller.downloadAssetsPdf,
                      ),
                      onDownloadAssetsExcel: () => _run(
                        context,
                        controller.downloadAssetsExcel,
                      ),
                    ),
                    const SizedBox(height: 22),
                    _StatsGrid(
                      totalAssetsValue: controller.totalAssetsValue,
                      expectedMonthlyIncome: controller.expectedMonthlyIncome,
                      totalCapitalExpenditure:
                          controller.totalCapitalExpenditure,
                    ),
                    const SizedBox(height: 22),
                    _TabSwitcher(
                      selectedTab: controller.selectedTab,
                      onChanged: controller.changeTab,
                    ),
                    const SizedBox(height: 22),
                    if (controller.showingCachedData) const _OfflineBanner(),
                    if (controller.error != null) ...[
                      _ErrorBanner(message: controller.error!),
                      const SizedBox(height: 14),
                    ],
                    if (controller.selectedTab == RealEstateAssetTab.assets)
                      _AssetsCard(
                        assets: filteredAssets,
                        loading:
                            controller.loading && controller.assets.isEmpty,
                        searchChanged: (value) {
                          setState(() => search = value);
                        },
                        onAdd: () => _showAssetForm(context),
                        onEdit: (asset) => _showAssetForm(context, asset),
                      )
                    else
                      _CapitalExpenditureCard(
                        assets: controller.assets,
                        expenditures: filteredCapex,
                        loading: controller.loading &&
                            controller.capitalExpenditures.isEmpty,
                        searchChanged: (value) {
                          setState(() => search = value);
                        },
                        onAdd: () => _showCapexForm(context),
                        onEdit: (item) => _showCapexForm(context, item),
                        onDelete: (item) => _confirmDeleteCapex(context, item),
                      ),
                  ],
                ),
              ),
            ),
            if (controller.saving || controller.actionLoading)
              Container(
                color: Colors.black.withValues(alpha: .08),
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

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _showAssetForm(
    BuildContext context, [
    AssetModel? asset,
  ]) async {
    final assetController = context.read<AssetController>();
    final tenantController = context.read<TenantController>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: assetController),
            ChangeNotifierProvider.value(value: tenantController),
          ],
          child: _AssetFormSheet(asset: asset),
        );
      },
    );

    if (saved == true && context.mounted) {
      await assetController.load();
    }
  }

  Future<void> _showCapexForm(
    BuildContext context, [
    CapitalExpenditureModel? expenditure,
  ]) async {
    final controller = context.read<AssetController>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return ChangeNotifierProvider.value(
          value: controller,
          child: _CapexFormSheet(expenditure: expenditure),
        );
      },
    );

    if (saved == true && context.mounted) {
      await controller.load();
    }
  }

  Future<void> _confirmDeleteCapex(
    BuildContext context,
    CapitalExpenditureModel item,
  ) async {
    final controller = context.read<AssetController>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete capital expenditure?'),
        content: Text('Are you sure you want to delete ${item.category}?'),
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
            label: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await _run(context, () => controller.deleteCapitalExpenditure(item.id));
  }
}

class _HeroHeader extends StatelessWidget {
  final bool refreshing;
  final RealEstateAssetTab selectedTab;
  final VoidCallback onAddAsset;
  final VoidCallback onAddCapex;
  final VoidCallback onDownloadAssetsPdf;
  final VoidCallback onDownloadAssetsExcel;

  const _HeroHeader({
    required this.refreshing,
    required this.selectedTab,
    required this.onAddAsset,
    required this.onAddCapex,
    required this.onDownloadAssetsPdf,
    required this.onDownloadAssetsExcel,
  });

  @override
  Widget build(BuildContext context) {
    final addingAsset = selectedTab == RealEstateAssetTab.assets;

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
                refreshing
                    ? 'Real Estate Assets • Syncing...'
                    : 'Real Estate Assets',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Manage assets, tenants, income and capital expenditures',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          );

          final actions = Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: onDownloadAssetsPdf,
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
                onPressed: onDownloadAssetsExcel,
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
                onPressed: addingAsset ? onAddAsset : onAddCapex,
                icon: const Icon(LucideIcons.plus),
                label: Text(addingAsset ? 'Add Asset' : 'Add Capex'),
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
              children: [
                title,
                const SizedBox(height: 22),
                actions,
              ],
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
  final double totalAssetsValue;
  final double expectedMonthlyIncome;
  final double totalCapitalExpenditure;

  const _StatsGrid({
    required this.totalAssetsValue,
    required this.expectedMonthlyIncome,
    required this.totalCapitalExpenditure,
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
          title: 'Total Assets Value',
          value: money.format(totalAssetsValue),
          subtitle: 'Total property value',
          icon: LucideIcons.building2,
          yellowIcon: true,
        ),
        _StatCard(
          title: 'Expected Monthly Income',
          value: money.format(expectedMonthlyIncome),
          subtitle: 'Monthly rental income',
          icon: LucideIcons.dollarSign,
        ),
        _StatCard(
          title: 'Capital Expenditure',
          value: money.format(totalCapitalExpenditure),
          subtitle: 'Total spent on improvements',
          icon: LucideIcons.trendingDown,
          dangerIcon: true,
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
  final bool dangerIcon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    this.yellowIcon = false,
    this.dangerIcon = false,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = dangerIcon
        ? AppColors.red
        : yellowIcon
            ? AppColors.yellow
            : AppColors.navy;

    final bgColor = dangerIcon
        ? const Color(0xFFFFE7E7)
        : yellowIcon
            ? AppColors.softYellow
            : const Color(0xFFEFF3F7);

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
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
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

class _TabSwitcher extends StatelessWidget {
  final RealEstateAssetTab selectedTab;
  final ValueChanged<RealEstateAssetTab> onChanged;

  const _TabSwitcher({
    required this.selectedTab,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SegmentButton(
            title: 'Assets',
            selected: selectedTab == RealEstateAssetTab.assets,
            onTap: () => onChanged(RealEstateAssetTab.assets),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SegmentButton(
            title: 'Capital Expenditures',
            selected: selectedTab == RealEstateAssetTab.capitalExpenditures,
            onTap: () => onChanged(RealEstateAssetTab.capitalExpenditures),
          ),
        ),
      ],
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String title;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return selected
        ? ElevatedButton(
            onPressed: onTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.darkNavy,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: Text(title),
          )
        : OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: Text(title),
          );
  }
}

class _AssetsCard extends StatelessWidget {
  final List<AssetModel> assets;
  final bool loading;
  final ValueChanged<String> searchChanged;
  final VoidCallback onAdd;
  final ValueChanged<AssetModel> onEdit;

  const _AssetsCard({
    required this.assets,
    required this.loading,
    required this.searchChanged,
    required this.onAdd,
    required this.onEdit,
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
                        'All Assets',
                        style: TextStyle(
                          color: AppColors.textDark,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Manage your real estate portfolio',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(LucideIcons.plus),
                  label: const Text('Add Asset'),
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
                  hintText: 'Search assets',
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
          else if (assets.isEmpty)
            const Padding(
              padding: EdgeInsets.all(34),
              child: Text(
                'No assets found',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else if (isMobile)
            Column(
              children: assets
                  .map(
                    (asset) => _MobileAssetTile(
                      asset: asset,
                      onEdit: () => onEdit(asset),
                    ),
                  )
                  .toList(),
            )
          else
            _AssetsTable(
              assets: assets,
              onEdit: onEdit,
            ),
        ],
      ),
    );
  }
}

class _AssetsTable extends StatelessWidget {
  final List<AssetModel> assets;
  final ValueChanged<AssetModel> onEdit;

  const _AssetsTable({
    required this.assets,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(symbol: '\$');

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 56,
        headingTextStyle: const TextStyle(
          color: AppColors.textDark,
          fontWeight: FontWeight.w900,
        ),
        columns: const [
          DataColumn(label: Text('Asset Name')),
          DataColumn(label: Text('Value')),
          DataColumn(label: Text('Monthly Income')),
          DataColumn(label: Text('Current Tenant')),
          DataColumn(label: Text('Address')),
          DataColumn(label: Text('Actions')),
        ],
        rows: assets.map((asset) {
          return DataRow(
            cells: [
              DataCell(
                Row(
                  children: [
                    const Icon(
                      LucideIcons.home,
                      size: 18,
                      color: AppColors.navy,
                    ),
                    const SizedBox(width: 8),
                    Text(asset.assetName),
                  ],
                ),
              ),
              DataCell(Text(money.format(asset.valueAtStart))),
              DataCell(
                Chip(
                  label: Text('${money.format(asset.expectedMonthlyIncome)}/mo'),
                  visualDensity: VisualDensity.compact,
                  labelStyle: const TextStyle(
                    color: AppColors.green,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              DataCell(Text(_displayDash(asset.currentTenantName))),
              DataCell(Text(_displayDash(asset.address))),
              DataCell(
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(LucideIcons.pencil, size: 18),
                  onPressed: () => onEdit(asset),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _MobileAssetTile extends StatelessWidget {
  final AssetModel asset;
  final VoidCallback onEdit;

  const _MobileAssetTile({
    required this.asset,
    required this.onEdit,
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
              const Icon(LucideIcons.home, color: AppColors.navy),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  asset.assetName,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(LucideIcons.pencil, size: 18),
                onPressed: onEdit,
              ),
            ],
          ),
          const SizedBox(height: 10),
          _InfoLine('Value', money.format(asset.valueAtStart)),
          _InfoLine(
            'Monthly Income',
            '${money.format(asset.expectedMonthlyIncome)}/mo',
            valueColor: AppColors.green,
          ),
          _InfoLine('Tenant', _displayDash(asset.currentTenantName)),
          _InfoLine('Address', _displayDash(asset.address)),
          _InfoLine(
            'Depreciation',
            '${asset.depreciationPercentage.toStringAsFixed(2)}%',
          ),
        ],
      ),
    );
  }
}

class _CapitalExpenditureCard extends StatelessWidget {
  final List<AssetModel> assets;
  final List<CapitalExpenditureModel> expenditures;
  final bool loading;
  final ValueChanged<String> searchChanged;
  final VoidCallback onAdd;
  final ValueChanged<CapitalExpenditureModel> onEdit;
  final ValueChanged<CapitalExpenditureModel> onDelete;

  const _CapitalExpenditureCard({
    required this.assets,
    required this.expenditures,
    required this.loading,
    required this.searchChanged,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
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
                        'Capital Expenditures',
                        style: TextStyle(
                          color: AppColors.textDark,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Track property improvements and capital costs',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(LucideIcons.plus),
                  label: const Text('Add Capex'),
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
                  hintText: 'Search expenditures',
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
          else if (expenditures.isEmpty)
            const Padding(
              padding: EdgeInsets.all(34),
              child: Text(
                'No capital expenditures found',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else if (isMobile)
            Column(
              children: expenditures
                  .map(
                    (item) => _MobileCapexTile(
                      item: item,
                      assetName: _assetName(assets, item.assetId),
                      onEdit: () => onEdit(item),
                      onDelete: () => onDelete(item),
                    ),
                  )
                  .toList(),
            )
          else
            _CapexTable(
              assets: assets,
              expenditures: expenditures,
              onEdit: onEdit,
              onDelete: onDelete,
            ),
        ],
      ),
    );
  }
}

class _CapexTable extends StatelessWidget {
  final List<AssetModel> assets;
  final List<CapitalExpenditureModel> expenditures;
  final ValueChanged<CapitalExpenditureModel> onEdit;
  final ValueChanged<CapitalExpenditureModel> onDelete;

  const _CapexTable({
    required this.assets,
    required this.expenditures,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(symbol: '\$');

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 48,
        headingTextStyle: const TextStyle(
          color: AppColors.textDark,
          fontWeight: FontWeight.w900,
        ),
        columns: const [
          DataColumn(label: Text('Asset')),
          DataColumn(label: Text('Category')),
          DataColumn(label: Text('Date')),
          DataColumn(label: Text('Amount')),
          DataColumn(label: Text('Reason')),
          DataColumn(label: Text('Narration')),
          DataColumn(label: Text('Actions')),
        ],
        rows: expenditures.map((item) {
          return DataRow(
            cells: [
              DataCell(Text(_assetName(assets, item.assetId))),
              DataCell(Text(item.category)),
              DataCell(Text(_formatDate(item.dateOfCapture))),
              DataCell(
                Text(
                  money.format(item.amount),
                  style: const TextStyle(
                    color: AppColors.red,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              DataCell(Text(_displayDash(item.reason))),
              DataCell(Text(_displayDash(item.narration))),
              DataCell(
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(LucideIcons.pencil, size: 18),
                      onPressed: () => onEdit(item),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(
                        LucideIcons.trash2,
                        color: AppColors.red,
                        size: 18,
                      ),
                      onPressed: () => onDelete(item),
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

class _MobileCapexTile extends StatelessWidget {
  final CapitalExpenditureModel item;
  final String assetName;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MobileCapexTile({
    required this.item,
    required this.assetName,
    required this.onEdit,
    required this.onDelete,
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
              const Icon(LucideIcons.trendingDown, color: AppColors.red),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.category,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(LucideIcons.pencil, size: 18),
                onPressed: onEdit,
              ),
              IconButton(
                icon: const Icon(
                  LucideIcons.trash2,
                  color: AppColors.red,
                  size: 18,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
          const SizedBox(height: 10),
          _InfoLine('Asset', assetName),
          _InfoLine('Date', _formatDate(item.dateOfCapture)),
          _InfoLine(
            'Amount',
            money.format(item.amount),
            valueColor: AppColors.red,
          ),
          _InfoLine('Reason', _displayDash(item.reason)),
          _InfoLine('Narration', _displayDash(item.narration)),
        ],
      ),
    );
  }
}

class _AssetFormSheet extends StatefulWidget {
  final AssetModel? asset;

  const _AssetFormSheet({
    this.asset,
  });

  @override
  State<_AssetFormSheet> createState() => _AssetFormSheetState();
}

class _AssetFormSheetState extends State<_AssetFormSheet> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController assetNameController;
  late final TextEditingController valueController;
  late final TextEditingController depreciationController;
  late final TextEditingController incomeController;
  late final TextEditingController addressController;

  int selectedTenantId = 0;
  DateTime dateOfUnleash = DateTime.now();
  bool saving = false;

  @override
  void initState() {
    super.initState();

    final asset = widget.asset;

    assetNameController = TextEditingController(text: asset?.assetName ?? '');
    valueController = TextEditingController(
      text: asset?.valueAtStart.toString() ?? '',
    );
    depreciationController = TextEditingController(
      text: asset?.depreciationPercentage.toString() ?? '0',
    );
    incomeController = TextEditingController(
      text: asset?.expectedMonthlyIncome.toString() ?? '',
    );
    addressController = TextEditingController(text: asset?.address ?? '');
    dateOfUnleash = asset?.dateOfUnleash ?? DateTime.now();
    selectedTenantId = asset?.currentTenantId ?? 0;
  }

  @override
  void dispose() {
    assetNameController.dispose();
    valueController.dispose();
    depreciationController.dispose();
    incomeController.dispose();
    addressController.dispose();
    super.dispose();
  }

  double _toDouble(TextEditingController controller) {
    return double.tryParse(controller.text.trim()) ?? 0;
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => saving = true);

    final tenants = context.read<TenantController>().tenants;
    final selectedTenant = selectedTenantId == 0
        ? null
        : tenants.firstWhere((t) => t.id == selectedTenantId);

    final asset = AssetModel(
      id: widget.asset?.id ?? 0,
      assetName: assetNameController.text.trim(),
      valueAtStart: _toDouble(valueController),
      dateOfUnleash: dateOfUnleash,
      currentTenantId: selectedTenantId,
      currentTenantName: selectedTenant?.fullName ?? 'Vacant',
      depreciationPercentage: _toDouble(depreciationController),
      expectedMonthlyIncome: _toDouble(incomeController),
      address: addressController.text.trim(),
      createdAt: widget.asset?.createdAt,
      updatedAt: widget.asset?.updatedAt,
    );

    try {
      final controller = context.read<AssetController>();

      if (widget.asset == null) {
        await controller.captureAsset(asset);
      } else {
        await controller.updateAsset(asset);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.asset != null;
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
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      editing ? 'Edit Asset' : 'Add Asset',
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
                  controller: assetNameController,
                  label: 'Asset Name',
                  requiredField: true,
                ),
                _FormField(
                  controller: valueController,
                  label: 'Value At Start',
                  number: true,
                  requiredField: true,
                ),
                _DatePickerTile(
                  label: 'Date of Unleash',
                  date: dateOfUnleash,
                  onPick: (date) => setState(() => dateOfUnleash = date),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  initialValue: selectedTenantId,
                  decoration: _inputDecoration('Current Tenant'),
                  items: [
                    const DropdownMenuItem(
                      value: 0,
                      child: Text('Vacant'),
                    ),
                    ...context.watch<TenantController>().tenants.map((tenant) {
                      return DropdownMenuItem(
                        value: tenant.id,
                        child: Text(tenant.fullName),
                      );
                    }),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => selectedTenantId = value);
                    }
                  },
                ),
                const SizedBox(height: 14),
                _FormField(
                  controller: depreciationController,
                  label: 'Depreciation Percentage',
                  number: true,
                ),
                _FormField(
                  controller: incomeController,
                  label: 'Expected Monthly Income',
                  number: true,
                  requiredField: true,
                ),
                _FormField(
                  controller: addressController,
                  label: 'Address',
                  requiredField: true,
                  maxLines: 2,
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
                    label: Text(saving ? 'Saving...' : 'Save Asset'),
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

class _CapexFormSheet extends StatefulWidget {
  final CapitalExpenditureModel? expenditure;

  const _CapexFormSheet({
    this.expenditure,
  });

  @override
  State<_CapexFormSheet> createState() => _CapexFormSheetState();
}

class _CapexFormSheetState extends State<_CapexFormSheet> {
  final formKey = GlobalKey<FormState>();

  int? assetId;
  DateTime dateOfCapture = DateTime.now();

  late final TextEditingController categoryController;
  late final TextEditingController amountController;
  late final TextEditingController reasonController;
  late final TextEditingController narrationController;

  bool saving = false;

  @override
  void initState() {
    super.initState();

    final item = widget.expenditure;

    assetId = item?.assetId;
    dateOfCapture = item?.dateOfCapture ?? DateTime.now();
    categoryController = TextEditingController(text: item?.category ?? '');
    amountController =
        TextEditingController(text: item?.amount.toString() ?? '');
    reasonController = TextEditingController(text: item?.reason ?? '');
    narrationController = TextEditingController(text: item?.narration ?? '');
  }

  @override
  void dispose() {
    categoryController.dispose();
    amountController.dispose();
    reasonController.dispose();
    narrationController.dispose();
    super.dispose();
  }

  double _toDouble(TextEditingController controller) {
    return double.tryParse(controller.text.trim()) ?? 0;
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => saving = true);

    final expenditure = CapitalExpenditureModel(
      id: widget.expenditure?.id ?? 0,
      assetId: assetId ?? 0,
      category: categoryController.text.trim(),
      dateOfCapture: dateOfCapture,
      amount: _toDouble(amountController),
      reason: reasonController.text.trim(),
      narration: narrationController.text.trim(),
      createdAt: widget.expenditure?.createdAt,
      updatedAt: widget.expenditure?.updatedAt,
    );

    try {
      final controller = context.read<AssetController>();

      if (widget.expenditure == null) {
        await controller.captureCapitalExpenditure(expenditure);
      } else {
        await controller.updateCapitalExpenditure(expenditure);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.expenditure != null;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final assets = context.watch<AssetController>().assets;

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
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      editing
                          ? 'Edit Capital Expenditure'
                          : 'Add Capital Expenditure',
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
                DropdownButtonFormField<int>(
                  value: assetId,
                  decoration: _inputDecoration('Asset'),
                  items: assets.map((asset) {
                    return DropdownMenuItem(
                      value: asset.id,
                      child: Text(asset.assetName),
                    );
                  }).toList(),
                  validator: (value) =>
                      value == null ? 'Asset is required' : null,
                  onChanged: (value) => setState(() => assetId = value),
                ),
                const SizedBox(height: 14),
                _FormField(
                  controller: categoryController,
                  label: 'Category',
                  requiredField: true,
                ),
                _DatePickerTile(
                  label: 'Date of Capture',
                  date: dateOfCapture,
                  onPick: (date) => setState(() => dateOfCapture = date),
                ),
                const SizedBox(height: 14),
                _FormField(
                  controller: amountController,
                  label: 'Amount',
                  number: true,
                  requiredField: true,
                ),
                _FormField(
                  controller: reasonController,
                  label: 'Reason',
                  requiredField: true,
                ),
                _FormField(
                  controller: narrationController,
                  label: 'Narration',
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
                        : const Icon(LucideIcons.save),
                    label: Text(saving ? 'Saving...' : 'Save Expenditure'),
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

class _FormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool number;
  final bool requiredField;
  final int maxLines;

  const _FormField({
    required this.controller,
    required this.label,
    this.number = false,
    this.requiredField = false,
    this.maxLines = 1,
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
            : TextInputType.text,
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
        decoration: _inputDecoration(label).copyWith(
          suffixIcon: const Icon(LucideIcons.calendarDays),
        ),
        child: Text(_formatDate(date)),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoLine(
    this.label,
    this.value, {
    this.valueColor,
  });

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
              'You are viewing saved real estate data. Online refresh is unavailable.',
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

  const _ErrorBanner({
    required this.message,
  });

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
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
    ),
  );
}

String _formatDate(DateTime? date) {
  if (date == null) return '-';
  return DateFormat('dd/MM/yyyy').format(date);
}

String _displayDash(String value) {
  return value.trim().isEmpty ? '-' : value;
}

String _assetName(List<AssetModel> assets, int assetId) {
  final matches = assets.where((asset) => asset.id == assetId);
  if (matches.isEmpty) return 'Asset #$assetId';
  return matches.first.assetName;
}
