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
import '../data/rental_payment_local_data_source.dart';
import '../data/rental_payment_model.dart';
import '../data/rental_payment_remote_data_source.dart';
import '../data/rental_payment_repository.dart';
import 'rental_payment_controller.dart';

class RentalCollectionPage extends StatelessWidget {
  const RentalCollectionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthController>().authService;

    return ChangeNotifierProvider(
      create: (_) => RentalPaymentController(
        repository: RentalPaymentRepository(
          remote: RentalPaymentRemoteDataSource(
            apiClient: ApiClient(authService: authService),
          ),
          local: RentalPaymentLocalDataSource(),
        ),
      )..load(),
      child: const _RentalCollectionView(),
    );
  }
}

class _RentalCollectionView extends StatefulWidget {
  const _RentalCollectionView();

  @override
  State<_RentalCollectionView> createState() => _RentalCollectionViewState();
}

class _RentalCollectionViewState extends State<_RentalCollectionView> {
  String search = '';
  DateTime? fromDate;
  DateTime? toDate;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<RentalPaymentController>();

    final filtered = controller.payments.where((payment) {
      final query = search.toLowerCase();

      return payment.assetName.toLowerCase().contains(query) ||
          payment.paidBy.toLowerCase().contains(query) ||
          _getMonthName(payment.generalMonth).toLowerCase().contains(query);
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
                      onAdd: () => _showPaymentForm(context),
                      onPdf: () => _run(context, controller.downloadAllPdf),
                      onExcel: () => _run(context, controller.downloadAllExcel),
                    ),
                    const SizedBox(height: 22),
                    _StatsGrid(
                      totalCollected: controller.totalCollected,
                      expectedAmount: controller.expectedAmount,
                      totalVariance: controller.totalVariance,
                    ),
                    const SizedBox(height: 22),
                    _DateFilterCard(
                      fromDate: fromDate,
                      toDate: toDate,
                      onFromPick: (date) => setState(() => fromDate = date),
                      onToPick: (date) => setState(() => toDate = date),
                      onFilter: () {
                        if (fromDate == null || toDate == null) return;

                        controller.filterByDateRange(
                          startDate: fromDate!,
                          endDate: toDate!,
                        );
                      },
                      onReset: () {
                        setState(() {
                          fromDate = null;
                          toDate = null;
                        });
                        controller.load();
                      },
                    ),
                    const SizedBox(height: 22),
                    if (controller.showingCachedData) const _OfflineBanner(),
                    if (controller.error != null) ...[
                      _ErrorBanner(message: controller.error!),
                      const SizedBox(height: 14),
                    ],
                    _PaymentsCard(
                      payments: filtered,
                      loading:
                          controller.loading && controller.payments.isEmpty,
                      searchChanged: (value) => setState(() => search = value),
                      onAdd: () => _showPaymentForm(context),
                      onEdit: (payment) => _showPaymentForm(context, payment),
                      onDelete: (payment) =>
                          _confirmDeletePayment(context, payment),
                      onRestore: (payment) => _run(
                        context,
                        () => controller.restorePayment(payment.id),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (controller.saving || controller.actionLoading)
              Container(
                color: Colors.black.withAlpha(20),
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

  Future<void> _showPaymentForm(
    BuildContext context, [
    RentalPaymentModel? payment,
  ]) async {
    final controller = context.read<RentalPaymentController>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return ChangeNotifierProvider.value(
          value: controller,
          child: _RentalPaymentFormSheet(payment: payment),
        );
      },
    );

    if (saved == true && context.mounted) {
      await controller.load();
    }
  }

  Future<void> _confirmDeletePayment(
    BuildContext context,
    RentalPaymentModel payment,
  ) async {
    final controller = context.read<RentalPaymentController>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete payment?'),
        content: Text(
          'Are you sure you want to delete payment from ${payment.paidBy}?',
        ),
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

    await _run(context, () => controller.deletePayment(payment.id));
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
                refreshing
                    ? 'Rental Collection • Syncing...'
                    : 'Rental Collection',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Track and manage rental payments',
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
                label: const Text('Record Payment'),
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
  final double totalCollected;
  final double expectedAmount;
  final double totalVariance;

  const _StatsGrid({
    required this.totalCollected,
    required this.expectedAmount,
    required this.totalVariance,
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
          title: 'Total Collected',
          value: money.format(totalCollected),
          subtitle: 'Total rental income',
          icon: LucideIcons.dollarSign,
          yellowIcon: true,
        ),
        _StatCard(
          title: 'Expected Amount',
          value: money.format(expectedAmount),
          subtitle: 'Expected total',
          icon: LucideIcons.trendingUp,
        ),
        _StatCard(
          title: totalVariance >= 0 ? 'Excess' : 'Shortfall',
          value: money.format(totalVariance),
          subtitle: 'Overall variance',
          icon: totalVariance >= 0
              ? LucideIcons.trendingUp
              : LucideIcons.trendingDown,
          warningIcon: true,
          dangerIcon: totalVariance < 0,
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
  final bool warningIcon;
  final bool dangerIcon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    this.yellowIcon = false,
    this.warningIcon = false,
    this.dangerIcon = false,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = dangerIcon
        ? AppColors.red
        : warningIcon
            ? const Color(0xFFB8860B)
            : yellowIcon
                ? AppColors.yellow
                : AppColors.navy;

    final bgColor = dangerIcon
        ? const Color(0xFFFFE7E7)
        : warningIcon || yellowIcon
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
                  style: TextStyle(
                    color: dangerIcon
                        ? AppColors.red
                        : warningIcon
                            ? const Color(0xFFB8860B)
                            : AppColors.textDark,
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

class _DateFilterCard extends StatelessWidget {
  final DateTime? fromDate;
  final DateTime? toDate;
  final ValueChanged<DateTime> onFromPick;
  final ValueChanged<DateTime> onToPick;
  final VoidCallback onFilter;
  final VoidCallback onReset;

  const _DateFilterCard({
    required this.fromDate,
    required this.toDate,
    required this.onFromPick,
    required this.onToPick,
    required this.onFilter,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 760;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderYellow),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Filter by Date Range',
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 18),
          if (compact)
            Column(
              children: [
                _DatePickerTile(
                  label: 'From',
                  date: fromDate ?? DateTime.now(),
                  placeholder: 'dd/mm/yyyy',
                  nullable: true,
                  onPick: onFromPick,
                ),
                const SizedBox(height: 14),
                _DatePickerTile(
                  label: 'To',
                  date: toDate ?? DateTime.now(),
                  placeholder: 'dd/mm/yyyy',
                  nullable: true,
                  onPick: onToPick,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: onFilter,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.darkNavy,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Filter'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onReset,
                        child: const Text('Reset'),
                      ),
                    ),
                  ],
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: _DatePickerTile(
                    label: 'From',
                    date: fromDate ?? DateTime.now(),
                    placeholder: 'dd/mm/yyyy',
                    nullable: true,
                    onPick: onFromPick,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _DatePickerTile(
                    label: 'To',
                    date: toDate ?? DateTime.now(),
                    placeholder: 'dd/mm/yyyy',
                    nullable: true,
                    onPick: onToPick,
                  ),
                ),
                const SizedBox(width: 14),
                ElevatedButton(
                  onPressed: onFilter,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.darkNavy,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Filter'),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: onReset,
                  child: const Text('Reset'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _PaymentsCard extends StatelessWidget {
  final List<RentalPaymentModel> payments;
  final bool loading;
  final ValueChanged<String> searchChanged;
  final VoidCallback onAdd;
  final ValueChanged<RentalPaymentModel> onEdit;
  final ValueChanged<RentalPaymentModel> onDelete;
  final ValueChanged<RentalPaymentModel> onRestore;

  const _PaymentsCard({
    required this.payments,
    required this.loading,
    required this.searchChanged,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    required this.onRestore,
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
                        'All Rental Payments',
                        style: TextStyle(
                          color: AppColors.textDark,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'View and manage rental collection records',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(LucideIcons.plus),
                  label: const Text('Record Payment'),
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
                  hintText: 'Search payments',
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
          else if (payments.isEmpty)
            const Padding(
              padding: EdgeInsets.all(34),
              child: Text(
                'No rental payments found.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else if (isMobile)
            Column(
              children: payments
                  .map(
                    (payment) => _MobilePaymentTile(
                      payment: payment,
                      onEdit: () => onEdit(payment),
                      onDelete: () => onDelete(payment),
                    ),
                  )
                  .toList(),
            )
          else
            _PaymentsTable(
              payments: payments,
              onEdit: onEdit,
              onDelete: onDelete,
            ),
        ],
      ),
    );
  }
}

class _PaymentsTable extends StatelessWidget {
  final List<RentalPaymentModel> payments;
  final ValueChanged<RentalPaymentModel> onEdit;
  final ValueChanged<RentalPaymentModel> onDelete;

  const _PaymentsTable({
    required this.payments,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(symbol: '\$');

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 42,
        headingTextStyle: const TextStyle(
          color: AppColors.textDark,
          fontWeight: FontWeight.w900,
        ),
        columns: const [
          DataColumn(label: Text('Property')),
          DataColumn(label: Text('Month')),
          DataColumn(label: Text('Payment Date')),
          DataColumn(label: Text('Paid By')),
          DataColumn(label: Text('Amount Paid')),
          DataColumn(label: Text('Expected')),
          DataColumn(label: Text('Variance')),
          DataColumn(label: Text('Actions')),
        ],
        rows: payments.map((payment) {
          final varianceColor =
              payment.shortfallExcess >= 0 ? AppColors.green : AppColors.red;

          return DataRow(
            cells: [
              DataCell(Text(payment.assetName)),
              DataCell(Text(_getMonthName(payment.generalMonth))),
              DataCell(Text(_formatDate(payment.dateOfPayment))),
              DataCell(Text(_displayDash(payment.paidBy))),
              DataCell(Text(money.format(payment.amountPaid))),
              DataCell(Text(money.format(payment.expectedAmount))),
              DataCell(
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    money.format(payment.shortfallExcess),
                    style: TextStyle(
                      color: varianceColor,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              DataCell(
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(LucideIcons.pencil, size: 18),
                      onPressed: () => onEdit(payment),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(
                        LucideIcons.trash2,
                        size: 18,
                        color: AppColors.red,
                      ),
                      onPressed: () => onDelete(payment),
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

class _MobilePaymentTile extends StatelessWidget {
  final RentalPaymentModel payment;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MobilePaymentTile({
    required this.payment,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(symbol: '\$');
    final varianceColor =
        payment.shortfallExcess >= 0 ? AppColors.green : AppColors.red;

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
                  payment.assetName,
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
          _InfoLine('Paid By', _displayDash(payment.paidBy)),
          _InfoLine('Month', _getMonthName(payment.generalMonth)),
          _InfoLine('Payment Date', _formatDate(payment.dateOfPayment)),
          _InfoLine('Amount Paid', money.format(payment.amountPaid)),
          _InfoLine('Expected', money.format(payment.expectedAmount)),
          _InfoLine(
            'Variance',
            money.format(payment.shortfallExcess),
            valueColor: varianceColor,
          ),
          _InfoLine('Days Applicable', payment.daysApplicable.toString()),
        ],
      ),
    );
  }
}

class _RentalPaymentFormSheet extends StatefulWidget {
  final RentalPaymentModel? payment;

  const _RentalPaymentFormSheet({
    this.payment,
  });

  @override
  State<_RentalPaymentFormSheet> createState() =>
      _RentalPaymentFormSheetState();
}

class _RentalPaymentFormSheetState extends State<_RentalPaymentFormSheet> {
  final formKey = GlobalKey<FormState>();

  List<AssetModel> assets = [];

  int? assetId;
  DateTime dateOfPayment = DateTime.now();
  DateTime startDateApplicable = DateTime.now();
  DateTime endDateApplicable = DateTime.now();
  int selectedMonth = DateTime.now().month;

  late final TextEditingController amountPaidController;
  late final TextEditingController paidByController;

  bool loadingAssets = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();

    final payment = widget.payment;

    assetId = payment?.assetId;
    dateOfPayment = payment?.dateOfPayment ?? DateTime.now();
    startDateApplicable = payment?.startDateApplicable ?? DateTime.now();
    endDateApplicable = payment?.endDateApplicable ?? DateTime.now();
    selectedMonth = payment?.generalMonth ?? DateTime.now().month;

    amountPaidController = TextEditingController(
      text: payment?.amountPaid.toString() ?? '',
    );
    paidByController = TextEditingController(text: payment?.paidBy ?? '');

    _loadAssets();
  }

  @override
  void dispose() {
    amountPaidController.dispose();
    paidByController.dispose();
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

    final payment = RentalPaymentModel(
      id: widget.payment?.id ?? 0,
      assetId: assetId ?? 0,
      dateOfPayment: dateOfPayment,
      startDateApplicable: startDateApplicable,
      endDateApplicable: endDateApplicable,
      generalMonth: selectedMonth,
      amountPaid: _toDouble(amountPaidController),
      paidBy: paidByController.text.trim(),
      expectedAmount: widget.payment?.expectedAmount ?? 0,
      daysApplicable: widget.payment?.daysApplicable ?? 0,
      shortfallExcess: widget.payment?.shortfallExcess ?? 0,
      createdAt: widget.payment?.createdAt,
      updatedAt: widget.payment?.updatedAt,
      asset: widget.payment?.asset,
    );

    try {
      final controller = context.read<RentalPaymentController>();

      if (widget.payment == null) {
        await controller.collectPayment(payment);
      } else {
        await controller.updatePayment(payment);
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
    final editing = widget.payment != null;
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
                            editing ? 'Edit Rental Payment' : 'Record Payment',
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
                      if (!editing)
                        DropdownButtonFormField<int>(
                          initialValue: assetId,
                          decoration: _inputDecoration('Asset / Property'),
                          items: assets.map((asset) {
                            return DropdownMenuItem(
                              value: asset.id,
                              child:
                                  Text('${asset.assetName} • ${asset.address}'),
                            );
                          }).toList(),
                          validator: (value) =>
                              value == null ? 'Asset is required' : null,
                          onChanged: (value) => setState(() => assetId = value),
                        ),
                      if (!editing) const SizedBox(height: 14),
                      _DatePickerTile(
                        label: 'Date of Payment',
                        date: dateOfPayment,
                        onPick: (date) => setState(() => dateOfPayment = date),
                      ),
                      const SizedBox(height: 14),
                      _DatePickerTile(
                        label: 'Start Date Applicable',
                        date: startDateApplicable,
                        onPick: (date) =>
                            setState(() => startDateApplicable = date),
                      ),
                      const SizedBox(height: 14),
                      _DatePickerTile(
                        label: 'End Date Applicable',
                        date: endDateApplicable,
                        onPick: (date) =>
                            setState(() => endDateApplicable = date),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<int>(
                        initialValue: selectedMonth,
                        decoration: _inputDecoration('General Month'),
                        items: List.generate(12, (index) {
                          final month = index + 1;
                          return DropdownMenuItem(
                            value: month,
                            child: Text(_getMonthName(month)),
                          );
                        }),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => selectedMonth = value);
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      _FormField(
                        controller: amountPaidController,
                        label: 'Amount Paid',
                        number: true,
                        requiredField: true,
                      ),
                      _FormField(
                        controller: paidByController,
                        label: 'Paid By',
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
                          label: Text(
                            saving ? 'Saving...' : 'Save Payment',
                          ),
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
  final String? placeholder;
  final bool nullable;

  const _DatePickerTile({
    required this.label,
    required this.date,
    required this.onPick,
    this.placeholder,
    this.nullable = false,
  });

  @override
  Widget build(BuildContext context) {
    final hasPlaceholder = nullable && placeholder != null;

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
        child: Text(
          hasPlaceholder ? placeholder! : _formatDate(date),
          style: TextStyle(
            color: hasPlaceholder ? AppColors.textMuted : AppColors.textDark,
          ),
        ),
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
              'You are viewing saved rental payments. Online refresh is unavailable.',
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

String _getMonthName(int month) {
  if (month < 1 || month > 12) return month.toString();
  return DateFormat('MMMM').format(DateTime(2024, month));
}
